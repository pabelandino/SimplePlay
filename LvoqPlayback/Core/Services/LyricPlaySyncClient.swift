//
//  LyricPlaySyncClient.swift
//  LvoqPlayback
//

import Foundation
import Network

@MainActor
final class LyricPlaySyncClient {
    enum ConnectionState: Equatable {
        case idle
        case searching
        case connected(String)
        case failed(String)
    }

    private(set) var connectionState: ConnectionState = .idle

    var hasResolvedEndpoint: Bool { resolvedEndpoint != nil }

    private var browsers: [NWBrowser] = []
    private var resolvedEndpoint: NWEndpoint?
    private var resolvedBonjourType: String?
    private var heartbeatTask: Task<Void, Never>?
    private let queue = DispatchQueue(label: "com.lvoqplayback.lyric-sync", qos: .userInitiated)
    private var syncSendBarrier: Task<Void, Never>?

    private static let browseTimeout: TimeInterval = 12
    private static let requestTimeout: TimeInterval = 5
    private static let loopbackTimeout: TimeInterval = 2

    func startBrowsing() {
        guard browsers.isEmpty else { return }
        connectionState = .searching
        resolvedEndpoint = nil
        resolvedBonjourType = nil

        for type in LyricPlaySync.browseTypes {
            startBrowser(for: type)
        }
    }

    /// Re-run Bonjour discovery after relaunch, network changes, or a stale endpoint.
    func restartDiscovery() {
        stopBrowsing()
        startBrowsing()
    }

    /// Waits until a Show host is browsed, or returns false on timeout.
    @discardableResult
    func ensureConnected(timeout: TimeInterval = 8) async -> Bool {
        if resolvedEndpoint != nil {
            return true
        }
        if browsers.isEmpty {
            startBrowsing()
        }
        do {
            try await waitForEndpoint(timeout: timeout)
            return true
        } catch {
            connectionState = .failed(error.localizedDescription)
            return false
        }
    }

    private func startBrowser(for type: String) {
        let parameters = NWParameters.tcp
        parameters.includePeerToPeer = true
        let browser = NWBrowser(
            for: .bonjour(type: type, domain: LyricPlaySync.bonjourDomain),
            using: parameters
        )

        browser.stateUpdateHandler = { [weak self] state in
            guard case .failed = state else { return }
            Task { @MainActor in
                self?.retireFailedBrowser(browser, type: type)
            }
        }

        browser.browseResultsChangedHandler = { [weak self] results, _ in
            Task { @MainActor in
                self?.handleBrowseResults(results, type: type)
            }
        }

        browser.start(queue: queue)
        browsers.append(browser)
    }

    /// A denied browse stays registered with mDNS and blocks the service Lvoq Show actually publishes.
    private func retireFailedBrowser(_ browser: NWBrowser, type: String) {
        browser.cancel()
        browsers.removeAll { $0 === browser }
        guard resolvedBonjourType == type else { return }
        resolvedEndpoint = nil
        resolvedBonjourType = nil
        if case .connected = connectionState {
            connectionState = .searching
        }
    }

    func stopBrowsing() {
        heartbeatTask?.cancel()
        heartbeatTask = nil
        browsers.forEach { $0.cancel() }
        browsers.removeAll()
        resolvedEndpoint = nil
        resolvedBonjourType = nil
        connectionState = .idle
    }

    func startHeartbeat() {
        guard heartbeatTask == nil else { return }
        heartbeatTask = Task {
            while !Task.isCancelled {
                try? await sendPresence()
                try? await Task.sleep(for: .seconds(5))
            }
        }
    }

    func sendPresence() async throws {
        let response = try await send(LyricPlaySyncMessage(kind: .presence))
        guard response.kind == .presenceAck || response.kind == .linkSectionAck else {
            if response.kind == .error, let message = response.errorMessage {
                throw LyricPlaySyncTransportError.serverError(message)
            }
            throw LyricPlaySyncTransportError.unexpectedResponse
        }
    }

    func requestCatalog() async throws -> LyricSlideCatalog {
        let response = try await send(LyricPlaySyncMessage(kind: .catalogRequest))
        guard response.kind == .catalogResponse, let catalog = response.catalog else {
            if response.kind == .error, let message = response.errorMessage {
                throw LyricPlaySyncTransportError.serverError(message)
            }
            throw LyricPlaySyncTransportError.unexpectedResponse
        }
        return catalog
    }

    func showSlide(_ command: ShowSlideCommand) async throws {
        _ = try await send(
            LyricPlaySyncMessage(kind: .showSlide, showSlide: command)
        )
    }

    func requestMediaCatalog() async throws -> ShowMediaCatalog {
        let response = try await send(LyricPlaySyncMessage(kind: .mediaCatalogRequest))
        guard response.kind == .mediaCatalogResponse, let catalog = response.mediaCatalog else {
            if response.kind == .error, let message = response.errorMessage {
                throw LyricPlaySyncTransportError.serverError(message)
            }
            throw LyricPlaySyncTransportError.unexpectedResponse
        }
        return catalog
    }

    func showMedia(_ command: ShowMediaCommand) async throws {
        let response = try await send(
            LyricPlaySyncMessage(kind: .showMedia, showMedia: command)
        )
        guard response.kind == .linkSectionAck else {
            if response.kind == .error, let message = response.errorMessage {
                throw LyricPlaySyncTransportError.serverError(message)
            }
            throw LyricPlaySyncTransportError.unexpectedResponse
        }
    }

    func linkSection(_ command: LinkSectionCommand) async throws {
        let response = try await send(
            LyricPlaySyncMessage(kind: .linkSection, linkSection: command)
        )
        guard response.kind == .linkSectionAck else {
            if response.kind == .error, let message = response.errorMessage {
                throw LyricPlaySyncTransportError.serverError(message)
            }
            throw LyricPlaySyncTransportError.unexpectedResponse
        }
    }

    private func handleBrowseResults(_ results: Set<NWBrowser.Result>, type: String) {
        guard let result = results.first else {
            if resolvedBonjourType == type {
                resolvedEndpoint = nil
                resolvedBonjourType = nil
                if case .connected = connectionState {
                    connectionState = .searching
                }
            }
            return
        }

        if resolvedBonjourType == LyricPlaySync.bonjourType, type == LyricPlaySync.legacyBonjourType {
            return
        }

        switch result.endpoint {
        case .service(let name, _, _, _):
            connectionState = .connected(name)
        default:
            connectionState = .connected(LyricPlaySync.serviceName)
        }

        resolvedEndpoint = result.endpoint
        resolvedBonjourType = type
    }

    private func send(_ message: LyricPlaySyncMessage) async throws -> LyricPlaySyncMessage {
        let waitForPrior = syncSendBarrier
        let sendTask = Task<LyricPlaySyncMessage, Error> {
            if let waitForPrior {
                await waitForPrior.value
            }
            return try await self.sendUnserialized(message)
        }
        syncSendBarrier = Task { _ = await sendTask.result }

        return try await sendTask.value
    }

    private func sendUnserialized(_ message: LyricPlaySyncMessage) async throws -> LyricPlaySyncMessage {
        if browsers.isEmpty {
            startBrowsing()
        }

        var bonjourFailed = false
        if let endpoint = resolvedEndpoint {
            do {
                return try await transmit(message, to: endpoint, timeout: Self.requestTimeout)
            } catch {
                invalidateResolvedEndpoint()
                bonjourFailed = true
            }
        }

        #if os(macOS)
        if let loopback = loopbackEndpoint() {
            do {
                let response = try await transmit(message, to: loopback, timeout: Self.loopbackTimeout)
                if resolvedEndpoint == nil {
                    connectionState = .connected(LyricPlaySync.serviceName)
                }
                return response
            } catch {
                // Lvoq Show is not on this Mac. Fall through to Bonjour on the LAN.
            }
        }
        #endif

        if bonjourFailed {
            restartBrowsersPreservingHeartbeat()
        }
        if resolvedEndpoint == nil {
            try await waitForEndpoint(timeout: Self.browseTimeout)
        }
        guard let endpoint = resolvedEndpoint else {
            throw LyricPlaySyncTransportError.noLvoqShowHost
        }
        return try await transmit(message, to: endpoint, timeout: Self.requestTimeout)
    }

    #if os(macOS)
    private func loopbackEndpoint() -> NWEndpoint? {
        guard let port = NWEndpoint.Port(rawValue: LyricPlaySync.loopbackPort) else { return nil }
        return .hostPort(host: NWEndpoint.Host(LyricPlaySync.loopbackHost), port: port)
    }
    #endif

    private func invalidateResolvedEndpoint() {
        resolvedEndpoint = nil
        resolvedBonjourType = nil
        if case .connected = connectionState {
            connectionState = .searching
        }
    }

    /// Re-browse without cancelling the presence heartbeat. `restartDiscovery` stops that task.
    private func restartBrowsersPreservingHeartbeat() {
        browsers.forEach { $0.cancel() }
        browsers.removeAll()
        resolvedEndpoint = nil
        resolvedBonjourType = nil
        startBrowsing()
    }

    /// Socket exchange only. Discovery waits outside this timeout, and cancellation
    /// resumes the continuation so a stuck connection cannot freeze the refresh button.
    private func transmit(
        _ message: LyricPlaySyncMessage,
        to endpoint: NWEndpoint,
        timeout: TimeInterval
    ) async throws -> LyricPlaySyncMessage {
        let gate = ResumeGate()
        let connectionBox = ConnectionBox()

        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                let parameters = NWParameters.tcp
                if case .hostPort = endpoint {
                    parameters.includePeerToPeer = false
                } else {
                    parameters.includePeerToPeer = true
                }
                let connection = NWConnection(to: endpoint, using: parameters)
                connectionBox.connection = connection
                var receivedBuffer = Data()

                func finish(_ result: Result<LyricPlaySyncMessage, Error>) {
                    gate.resume(continuation, with: result) {
                        connection.cancel()
                    }
                }

                connection.stateUpdateHandler = { state in
                    switch state {
                    case .ready:
                        do {
                            let payload = try LyricPlaySyncCodec.encode(message)
                            connection.send(content: payload, completion: .contentProcessed { error in
                                if let error {
                                    finish(.failure(error))
                                }
                            })
                            receiveResponse()
                        } catch {
                            finish(.failure(error))
                        }
                    case .failed(let error):
                        finish(.failure(error))
                    case .cancelled:
                        finish(.failure(LyricPlaySyncTransportError.timedOut))
                    default:
                        break
                    }
                }

                func receiveResponse() {
                    connection.receive(minimumIncompleteLength: 1, maximumLength: 65_536) { data, _, isComplete, error in
                        if let error {
                            finish(.failure(error))
                            return
                        }

                        if let data {
                            receivedBuffer.append(data)
                        }

                        if receivedBuffer.contains(0x0A) || isComplete {
                            do {
                                let response = try LyricPlaySyncCodec.decode(receivedBuffer)
                                finish(.success(response))
                            } catch {
                                finish(.failure(error))
                            }
                            return
                        }

                        receiveResponse()
                    }
                }

                connection.start(queue: queue)
                queue.asyncAfter(deadline: .now() + timeout) {
                    finish(.failure(LyricPlaySyncTransportError.timedOut))
                }
            }
        } onCancel: {
            connectionBox.connection?.cancel()
        }
    }

    private func waitForEndpoint(timeout: TimeInterval) async throws {
        let deadline = Date().addingTimeInterval(timeout)
        while resolvedEndpoint == nil, Date() < deadline {
            try await Task.sleep(for: .milliseconds(150))
        }
        if resolvedEndpoint == nil {
            throw LyricPlaySyncTransportError.noLvoqShowHost
        }
    }
}

private final class ResumeGate: @unchecked Sendable {
    private let lock = NSLock()
    private var resumed = false

    func resume(
        _ continuation: CheckedContinuation<LyricPlaySyncMessage, Error>,
        with result: Result<LyricPlaySyncMessage, Error>,
        cancel: () -> Void
    ) {
        lock.lock()
        let shouldResume = !resumed
        if shouldResume {
            resumed = true
        }
        lock.unlock()
        guard shouldResume else { return }
        cancel()
        continuation.resume(with: result)
    }
}

private final class ConnectionBox: @unchecked Sendable {
    var connection: NWConnection?
}

enum LyricPlaySyncTransportError: LocalizedError {
    case emptyResponse
    case noLvoqShowHost
    case unexpectedResponse
    case timedOut
    case serverError(String)

    var errorDescription: String? {
        switch self {
        case .emptyResponse:
            return L10n.Errors.emptyResponse
        case .noLvoqShowHost:
            return L10n.Errors.noHost
        case .unexpectedResponse:
            return L10n.Errors.unexpectedResponse
        case .timedOut:
            return L10n.Errors.syncTimedOut
        case .serverError(let message):
            return message
        }
    }
}
