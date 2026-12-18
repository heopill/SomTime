//
//  HomeFeature.swift
//  SomTime
//

import ComposableArchitecture
import Foundation
import UIKit

@Reducer
struct HomeFeature {
    @ObservableState
    struct State: Equatable {
        var isIslandOn = false
        var islandStartedAt: Date?
        var isPipOn = false
        @SharedReader(.clockDesign) var clockDesign
        @SharedReader(.clockColor) var clockColor
        @SharedReader(.isTwentyFourHour) var isTwentyFourHour
        @SharedReader(.showsSeconds) var showsSeconds
        @SharedReader(.showsDayPeriod) var showsDayPeriod
        @SharedReader(.islandIcon) var islandIcon
        @SharedReader(.pipAspectRatio) var pipAspectRatio
        @SharedReader(.pipPacer) var pipPacer
        /// 페이서 포인트 지갑 (페이서 버튼의 출석 표시에 읽고, 운영을 끝낸 페이서의 포인트를 돌려줄 때만 바꾼다)
        @Shared(.pacerWallet) var pacerWallet
        /// 서버 시간 화면에서 켠 시계. 켜져 있는 동안 일반 시계 토글은 꺼져 있다 (시계는 한 번에 하나만)
        @Shared(.serverClockSession) var serverClock
        /// 티켓팅 연습 타일을 눌러 본 적이 있는지 여부 (NEW 배지 숨김)
        @Shared(.hasOpenedTicketingPractice) var hasOpenedTicketingPractice
        /// 광고 동의 상태 (앱 실행 때 채우고, 각 화면의 배너와 설정이 읽는다)
        @Shared(.adConsent) var adConsent
        /// 업데이트 알림에서 "나중에"를 누른 앱스토어 버전
        @Shared(.skippedUpdateVersion) var skippedUpdateVersion
        /// "다시 보지 않기"를 누른 새 기능 안내 ID
        @Shared(.hiddenUpdateNoticeID) var hiddenUpdateNoticeID
        /// 이번 실행에서 새 기능 안내를 띄울지 이미 따져 봤는지 여부 (다른 화면에서 돌아와 onAppear가 다시 불려도 실행마다 한 번만 띄운다)
        var hasCheckedUpdateNotice = false
        @Presents var destination: Destination.State?
        @Presents var alert: AlertState<Action.Alert>?

        var displaySettings: ClockDisplaySettings {
            return ClockDisplaySettings(
                design: clockDesign,
                color: clockColor,
                isTwentyFourHour: isTwentyFourHour,
                showsSeconds: showsSeconds,
                showsDayPeriod: showsDayPeriod,
                islandIcon: islandIcon
            )
        }

        /// 서버 시간 시계에 쓸 설정 (지금 표시 설정 + 측정한 오프셋)
        func serverSettings(_ session: ServerClockSession) -> ClockDisplaySettings {
            var settings = displaySettings
            settings.serverTime = session.clock

            return settings
        }
    }

    enum Action {
        case onAppear
        case appBecameActive
        case clockSettingsChanged
        case pipStyleChanged
        case islandToggled(Bool)
        case islandStarted(Date)
        case islandStartFailed
        case islandRestored(Date)
        case islandEnded
        case pipToggled(Bool)
        case pipStartFailed
        case pipClosed
        case serverIslandStarted
        case serverIslandRestored(ServerTimeClock)
        case serverClockStartFailed(ServerTimeDisplayMode)
        case serverClockTargetPassed
        case adConsentGathered
        case appUpdateFound(AppUpdate)
        case settingsButtonTapped
        case pacerButtonTapped
        case serverTimeTileTapped
        case ticketingPracticeTileTapped
        case destination(PresentationAction<Destination.Action>)
        case alert(PresentationAction<Alert>)

        enum Alert: Equatable {
            case openSettingsTapped
            case updateTapped(URL)
            case updateLaterTapped(version: String)
            case noticeHideTapped
            case noticeConfirmTapped
        }
    }

    /// 지금 띄우는 새 기능 안내 ID. 안내 내용을 바꾸면 ID도 바꿔야 "다시 보지 않기"를 눌렀던 사람에게도 새 안내가 보인다
    private static let updateNoticeID = "christmas2026"

    private nonisolated enum CancelID {
        case islandEndObservation
        case pipStart
        case pipEventObservation
        case targetAutoStop
    }

    @Dependency(\.adClient) var adClient
    @Dependency(\.appUpdateClient) var appUpdateClient
    @Dependency(\.liveActivityClient) var liveActivityClient
    @Dependency(\.notificationClient) var notificationClient
    @Dependency(\.pipClockClient) var pipClockClient
    @Dependency(\.openURL) var openURL
    @Dependency(\.continuousClock) var clock
    @Dependency(\.date.now) var now

    var body: some Reducer<State, Action> {
        Reduce { state, action in
            switch action {
            case .onAppear:
                refundRetiredPacers(&state)
                // 앱을 다시 실행했을 때 이미 켜져 있는 Live Activity 상태를 복원한다 (서버 시간 시계인지 구분)
                return .merge(
                    .run { [hasServerClock = state.serverClock != nil] send in
                        // 실행 중인 서버 시간 시계가 없으면 남은 목표 시각 알림을 지운다
                        // (시계 없이 예약했던 이전 버전의 알림, 시계가 켜진 채 앱이 종료되어 남은 알림). 아일랜드가 복원되면 다시 예약한다
                        if !hasServerClock {
                            await notificationClient.removeTargetAlerts()
                        }
                        guard let running = await liveActivityClient.running() else { return }

                        if let serverTime = running.state.settings.serverTime {
                            await send(.serverIslandRestored(serverTime))
                        } else {
                            await send(.islandRestored(running.startedAt))
                        }
                    },
                    observePipEvents(),
                    .concatenate(
                        // 광고 동의를 받고(필요한 지역만 동의 창이 뜬다) 광고 SDK를 시작한다
                        .run { [adConsent = state.$adConsent] _ in
                            let consent = await adClient.start()
                            adConsent.withLock { $0 = consent }
                        },
                        // 동의 창과 겹치지 않도록 그다음에 새 기능 안내와 앱스토어 새 버전을 확인한다
                        .send(.adConsentGathered)
                    )
                )

            case .appBecameActive:
                // 아일랜드 서버 시간은 다시 그릴 때 스톱워치 기준(서버 자정)을 새로 잡으므로, 켜 둔 채 자정을 넘겨 24:xx가 됐어도 앱으로 돌아오면 바로잡힌다
                guard let session = state.serverClock, session.mode == .island else { return .none }

                return updateIsland(state.serverSettings(session))

            case .clockSettingsChanged:
                // 실행 중인 Live Activity와 PiP 시계에 바뀐 설정을 반영한다
                var effects: [Effect<Action>] = []
                if state.isIslandOn, state.islandStartedAt != nil {
                    effects.append(updateIsland(state.displaySettings))
                }
                if state.isPipOn {
                    effects.append(updatePip(state.displaySettings, state.pipAspectRatio, state.pipPacer))
                }
                if let session = state.serverClock {
                    let settings = state.serverSettings(session)
                    switch session.mode {
                    case .island: effects.append(updateIsland(settings))
                    case .pip: effects.append(updatePip(settings, state.pipAspectRatio, state.pipPacer))
                    }
                }

                return .merge(effects)

            case .pipStyleChanged:
                // 떠 있는 PiP 시계에 바뀐 창 비율 · 페이서를 반영한다
                if state.isPipOn {
                    return updatePip(state.displaySettings, state.pipAspectRatio, state.pipPacer)
                }
                if let session = state.serverClock, session.mode == .pip {
                    return updatePip(state.serverSettings(session), state.pipAspectRatio, state.pipPacer)
                }

                return .none

            case let .islandToggled(isOn):
                state.isIslandOn = isOn
                guard isOn else {
                    state.islandStartedAt = nil

                    return .merge(
                        .cancel(id: CancelID.islandEndObservation),
                        .run { _ in await liveActivityClient.end() }
                    )
                }

                // 서버 시간 시계가 켜져 있으면 먼저 끈다 (시계는 한 번에 하나만)
                let stopServerClock = stopServerClock(&state)
                let contentState = activityContentState(state.displaySettings)

                return .concatenate(
                    .cancel(id: CancelID.islandEndObservation),
                    stopServerClock,
                    .run { send in
                        do {
                            let startedAt = try await liveActivityClient.start(contentState)
                            await send(.islandStarted(startedAt))
                        } catch {
                            await send(.islandStartFailed)
                        }
                    }
                )

            case let .islandStarted(startedAt):
                state.islandStartedAt = startedAt

                return observeIslandEnd()

            case .islandStartFailed:
                state.isIslandOn = false
                state.islandStartedAt = nil
                state.alert = .liveActivitiesDisabled

                return .none

            case let .islandRestored(startedAt):
                state.isIslandOn = true
                state.islandStartedAt = startedAt
                let contentState = activityContentState(state.displaySettings)

                return .merge(
                    .run { _ in await liveActivityClient.update(contentState) },
                    observeIslandEnd()
                )

            case .islandEnded:
                state.isIslandOn = false
                state.islandStartedAt = nil
                guard state.serverClock?.mode == .island else { return .none }

                return clearServerClock(&state)

            case let .pipToggled(isOn):
                guard isOn else {
                    state.isPipOn = false

                    return .merge(
                        .cancel(id: CancelID.pipStart),
                        .run { _ in await pipClockClient.stop() }
                    )
                }
                guard DeviceCapability.supportsPictureInPicture else {
                    state.isPipOn = false
                    state.alert = .pipUnsupported

                    return .none
                }

                state.isPipOn = true
                // 서버 시간 시계가 켜져 있으면 먼저 끈다 (시계는 한 번에 하나만)
                let stopServerClock = stopServerClock(&state)
                let settings = state.displaySettings
                let aspectRatio = state.pipAspectRatio
                let pacer = state.pipPacer

                return .concatenate(
                    stopServerClock,
                    .run { send in
                        do {
                            try await pipClockClient.start(settings, aspectRatio, pacer)
                        } catch is CancellationError {
                            // 시작을 기다리는 중에 토글을 끈 경우
                        } catch {
                            await send(.pipStartFailed)
                        }
                    }
                    .cancellable(id: CancelID.pipStart, cancelInFlight: true)
                )

            case .pipStartFailed:
                state.isPipOn = false
                state.alert = .pipStartFailed

                return .none

            case .pipClosed:
                state.isPipOn = false
                guard state.serverClock?.mode == .pip else { return .none }

                return clearServerClock(&state)

            case let .destination(.presented(.serverTime(.delegate(.startRequested(session))))):
                return startServerClock(&state, session: session)

            case .destination(.presented(.serverTime(.delegate(.stopRequested)))):
                return stopServerClock(&state)

            case .serverIslandStarted:
                return observeIslandEnd()

            case let .serverIslandRestored(clock):
                let session = ServerClockSession(mode: .island, clock: clock)
                state.$serverClock.withLock { $0 = session }

                return .merge(
                    updateIsland(state.serverSettings(session)),
                    observeIslandEnd(),
                    syncTargetAlerts(state, session: session),
                    scheduleTargetAutoStop(session)
                )

            case let .serverClockStartFailed(mode):
                state.alert = mode == .island ? .liveActivitiesDisabled : .pipStartFailed
                guard state.serverClock?.mode == mode else { return .none }

                return clearServerClock(&state)

            case .serverClockTargetPassed:
                // 남은 시간이 0:00에서 멈춘 시계를 계속 띄워 두지 않도록 끈다
                return stopServerClock(&state)

            case .adConsentGathered:
                // 새 기능 안내를 띄웠으면 새 버전 확인은 안내를 닫은 뒤로 미룬다 (두 알림이 겹치지 않도록)
                guard !presentUpdateNoticeIfNeeded(&state) else { return .none }

                return checkForUpdate()

            case let .appUpdateFound(update):
                // "나중에"를 누른 버전이거나 다른 알림 · 화면이 떠 있으면 이번 실행에서는 알리지 않는다
                guard update.version != state.skippedUpdateVersion,
                      state.alert == nil,
                      state.destination == nil else { return .none }

                state.alert = .appUpdateAvailable(update)

                return .none

            case .settingsButtonTapped:
                state.destination = .settings(SettingsFeature.State())

                return .none

            case .pacerButtonTapped:
                state.destination = .pacer(PacerFeature.State())

                return .none

            case .serverTimeTileTapped:
                state.destination = .serverTime(ServerTimeFeature.State())

                return .none

            case .ticketingPracticeTileTapped:
                state.$hasOpenedTicketingPractice.withLock { $0 = true }
                state.destination = .ticketingPractice(TicketingPracticeFeature.State())

                return .none

            case .alert(.presented(.openSettingsTapped)):
                guard let settingsURL = URL(string: UIApplication.openSettingsURLString) else { return .none }

                return .run { _ in await openURL(settingsURL) }

            case let .alert(.presented(.updateTapped(storeURL))):
                return .run { _ in await openURL(storeURL) }

            case let .alert(.presented(.updateLaterTapped(version))):
                state.$skippedUpdateVersion.withLock { $0 = version }

                return .none

            case .alert(.presented(.noticeHideTapped)):
                state.$hiddenUpdateNoticeID.withLock { $0 = Self.updateNoticeID }

                return checkForUpdate()

            case .alert(.presented(.noticeConfirmTapped)):
                // 다음 실행 때 다시 띄운다
                return checkForUpdate()

            case .destination, .alert:
                return .none
            }
        }
        .ifLet(\.$destination, action: \.destination)
        .ifLet(\.$alert, action: \.alert)
    }

    /// 표시 설정으로 Live Activity 표시 상태를 만든다
    private func activityContentState(_ settings: ClockDisplaySettings) -> ClockActivityAttributes.ContentState {
        return ClockActivityAttributes.ContentState(settings: settings)
    }

    /// 실행 중인 Live Activity에 표시 설정을 반영한다
    private func updateIsland(_ settings: ClockDisplaySettings) -> Effect<Action> {
        let contentState = activityContentState(settings)

        return .run { _ in await liveActivityClient.update(contentState) }
    }

    /// 서버 시간 시계를 켠다. 홈의 일반 시계 토글은 끄고, 이미 같은 자리에서 실행 중이면 새 설정만 반영한다
    private func startServerClock(_ state: inout State, session: ServerClockSession) -> Effect<Action> {
        let previous = state.serverClock
        var effects: [Effect<Action>] = []

        // 일반 시계 끄기 (같은 자리는 새 시계가 이어받으므로 끝내지 않고 관찰 · 시작 대기만 취소한다)
        if state.isIslandOn {
            state.isIslandOn = false
            state.islandStartedAt = nil
            effects.append(.cancel(id: CancelID.islandEndObservation))
            if session.mode != .island {
                effects.append(.run { _ in await liveActivityClient.end() })
            }
        }
        if state.isPipOn {
            state.isPipOn = false
            effects.append(.cancel(id: CancelID.pipStart))
            if session.mode != .pip {
                effects.append(.run { _ in await pipClockClient.stop() })
            }
        }

        // 다른 자리에서 실행 중이던 서버 시간 시계 끄기
        if let previous, previous.mode != session.mode {
            effects.append(stopEffect(for: previous.mode))
        }

        state.$serverClock.withLock { $0 = session }
        // 목표 시각 알림은 서버 시간 시계가 켜져 있는 동안에만 둔다 (켤 때 · 목표 시각 · 오프셋이 바뀔 때 다시 맞춘다)
        effects.append(syncTargetAlerts(state, session: session))
        let settings = state.serverSettings(session)
        let aspectRatio = state.pipAspectRatio
        let pacer = state.pipPacer

        switch session.mode {
        case .island where previous?.mode == .island:
            effects.append(updateIsland(settings))

        case .island:
            let contentState = activityContentState(settings)
            effects.append(.cancel(id: CancelID.islandEndObservation))
            effects.append(.run { send in
                do {
                    _ = try await liveActivityClient.start(contentState)
                    await send(.serverIslandStarted)
                } catch {
                    await send(.serverClockStartFailed(.island))
                }
            })

        case .pip:
            // 이미 떠 있는 PiP는 창을 유지한 채 서버 시간으로 다시 그린다
            effects.append(
                .run { send in
                    do {
                        try await pipClockClient.start(settings, aspectRatio, pacer)
                    } catch is CancellationError {
                        // 시작을 기다리는 중에 끈 경우
                    } catch {
                        await send(.serverClockStartFailed(.pip))
                    }
                }
                .cancellable(id: CancelID.pipStart, cancelInFlight: true)
            )
        }

        // 자동 종료 예약은 목표 시각까지 기다리므로 시작 효과들과 따로 실행한다
        return .merge(
            .concatenate(effects),
            scheduleTargetAutoStop(session)
        )
    }

    /// 실행 중인 서버 시간 시계를 끈다 (없으면 아무것도 하지 않는다)
    private func stopServerClock(_ state: inout State) -> Effect<Action> {
        guard let session = state.serverClock else { return .none }

        return .merge(
            clearServerClock(&state),
            stopEffect(for: session.mode)
        )
    }

    /// 서버 시간 시계를 꺼진 상태로 바꾸고, 그 시계의 목표 시각 알림과 자동 종료 예약을 지운다
    private func clearServerClock(_ state: inout State) -> Effect<Action> {
        state.$serverClock.withLock { $0 = nil }

        return .merge(
            .cancel(id: CancelID.targetAutoStop),
            .run { _ in await notificationClient.removeTargetAlerts() }
        )
    }

    /// 목표 시각이 지나고 10초 뒤에 서버 시간 시계를 끄도록 예약한다 (목표 시각이 없으면 예약을 지운다).
    /// 아일랜드는 앱이 백그라운드에서 멈춰 있으면 그 시각에 끄지 못하고, 앱이 다시 실행되는 순간 끈다
    private func scheduleTargetAutoStop(_ session: ServerClockSession) -> Effect<Action> {
        guard let targetDate = session.clock.targetDate else {
            return .cancel(id: CancelID.targetAutoStop)
        }

        let stopDate = targetDate.addingTimeInterval(-session.clock.offset + ServerTimeTarget.autoStopDelay)
        let delay = max(stopDate.timeIntervalSince(now), 0)

        return .run { send in
            try await clock.sleep(for: .seconds(delay))
            await send(.serverClockTargetPassed)
        }
        .cancellable(id: CancelID.targetAutoStop, cancelInFlight: true)
    }

    /// 서버 시간 시계의 목표 시각에 맞춰 5 · 3 · 1분 전 알림을 예약한다 (목표 시각이 없으면 지운다)
    private func syncTargetAlerts(_ state: State, session: ServerClockSession) -> Effect<Action> {
        guard let targetDate = session.clock.targetDate else {
            return .run { _ in await notificationClient.removeTargetAlerts() }
        }

        let alert = ServerTimeTargetAlert(
            fireDate: targetDate.addingTimeInterval(-session.clock.offset),
            targetText: ClockTimeFormatter.string(
                from: targetDate,
                isTwentyFourHour: state.isTwentyFourHour,
                showsSeconds: false,
                showsDayPeriod: state.showsDayPeriod
            ),
            host: session.clock.host
        )

        return .run { _ in await notificationClient.scheduleTargetAlerts(alert) }
    }

    /// 해당 자리의 시계를 끄는 효과
    private func stopEffect(for mode: ServerTimeDisplayMode) -> Effect<Action> {
        switch mode {
        case .island:
            return .concatenate(
                .cancel(id: CancelID.islandEndObservation),
                .run { _ in await liveActivityClient.end() }
            )
        case .pip:
            return .concatenate(
                .cancel(id: CancelID.pipStart),
                .run { _ in await pipClockClient.stop() }
            )
        }
    }

    /// 실행 중인 Live Activity가 시스템이나 사용자에 의해 끝나는지 지켜본다
    private func observeIslandEnd() -> Effect<Action> {
        return .run { send in
            await liveActivityClient.ended()
            await send(.islandEnded)
        }
        .cancellable(id: CancelID.islandEndObservation, cancelInFlight: true)
    }

    /// 실행 뒤 처음 한 번 새 기능 안내를 띄운다. "다시 보지 않기"를 눌렀거나 다른 알림 · 화면이 떠 있으면 이번 실행에서는 띄우지 않는다 (띄웠으면 true)
    private func presentUpdateNoticeIfNeeded(_ state: inout State) -> Bool {
        guard !state.hasCheckedUpdateNotice else { return false }

        state.hasCheckedUpdateNotice = true
        guard state.hiddenUpdateNoticeID != Self.updateNoticeID,
              state.alert == nil,
              state.destination == nil else { return false }

        state.alert = .christmasNotice

        return true
    }

    /// 앱스토어에 새 버전이 있는지 확인하고, 있으면 알린다
    private func checkForUpdate() -> Effect<Action> {
        return .run { send in
            guard let update = await appUpdateClient.availableUpdate() else { return }

            await send(.appUpdateFound(update))
        }
    }

    /// 운영을 끝낸 페이서를 해제했던 만큼 포인트로 돌려주고 안내한다.
    /// 돌려줄 것이 없으면 지갑을 건드리지 않는다 (iCloud 동기화 전에 빈 지갑을 저장하지 않도록)
    private func refundRetiredPacers(_ state: inout State) {
        let wallet = state.pacerWallet
        let pending = PacerRetirement.retiredPacerIDs.filter {
            wallet.unlockedItems[$0] != nil && !wallet.refundedPacerIDs.contains($0)
        }
        guard !pending.isEmpty else { return }

        var refunded = 0
        state.$pacerWallet.withLock { refunded = $0.applyRetirements() }
        if refunded > 0 {
            state.alert = .pacersRefunded(points: refunded)
        }
    }

    /// 떠 있는 PiP 시계에 표시 설정, 창 비율, 페이서를 반영한다
    private func updatePip(_ settings: ClockDisplaySettings, _ aspectRatio: PipAspectRatio, _ pacer: PipPacer) -> Effect<Action> {
        return .run { _ in await pipClockClient.update(settings, aspectRatio, pacer) }
    }

    /// 사용자나 시스템이 PiP 창을 닫는지 지켜본다
    private func observePipEvents() -> Effect<Action> {
        return .run { send in
            for await event in await pipClockClient.events() {
                switch event {
                case .closed:
                    await send(.pipClosed)
                }
            }
        }
        .cancellable(id: CancelID.pipEventObservation, cancelInFlight: true)
    }
}

extension HomeFeature {
    @Reducer
    enum Destination {
        case settings(SettingsFeature)
        case pacer(PacerFeature)
        case serverTime(ServerTimeFeature)
        case ticketingPractice(TicketingPracticeFeature)
    }
}

extension HomeFeature.Destination.State: Equatable {}

extension AlertState where Action == HomeFeature.Action.Alert {
    static let liveActivitiesDisabled = AlertState {
        TextState("liveActivityDisabledTitle")
    } actions: {
        ButtonState(role: .cancel) {
            TextState("ok")
        }
        ButtonState(action: .openSettingsTapped) {
            TextState("openSettings")
        }
    } message: {
        TextState("liveActivityDisabledMessage")
    }

    static let pipUnsupported = AlertState {
        TextState("pipUnsupportedTitle")
    } actions: {
        ButtonState(role: .cancel) {
            TextState("ok")
        }
    } message: {
        TextState("pipUnsupportedMessage")
    }

    static let pipStartFailed = AlertState {
        TextState("pipStartFailedTitle")
    } actions: {
        ButtonState(role: .cancel) {
            TextState("ok")
        }
    } message: {
        TextState("pipStartFailedMessage")
    }

    /// 운영을 끝낸 페이서의 포인트를 돌려줬다는 알림
    static func pacersRefunded(points: Int) -> Self {
        return AlertState {
            TextState("pacerRefundedTitle")
        } actions: {
            ButtonState(role: .cancel) {
                TextState("ok")
            }
        } message: {
            TextState("pacerRefundedMessage \(points)")
        }
    }

    /// 크리스마스 테마(아일랜드 아이콘 · 스페셜 색상 4가지 · 페이서 5종)가 추가됐다는 안내
    static let christmasNotice = AlertState {
        TextState("christmasNoticeTitle")
    } actions: {
        ButtonState(action: .noticeHideTapped) {
            TextState("noticeDontShowAgain")
        }
        ButtonState(action: .noticeConfirmTapped) {
            TextState("ok")
        }
    } message: {
        TextState("christmasNoticeMessage")
    }

    /// 앱스토어에 새 버전이 나왔다는 알림
    static func appUpdateAvailable(_ update: AppUpdate) -> Self {
        return AlertState {
            TextState("appUpdateTitle")
        } actions: {
            ButtonState(role: .cancel, action: .updateLaterTapped(version: update.version)) {
                TextState("appUpdateLater")
            }
            ButtonState(action: .updateTapped(update.storeURL)) {
                TextState("appUpdateNow")
            }
        } message: {
            TextState("appUpdateMessage")
        }
    }
}
