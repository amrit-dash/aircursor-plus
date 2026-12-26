import SwiftUI
import AirCursorCore

/// Settings for pointing with the closed AirPods case: connection, calibration, tuning, taps and hold keys.
struct CaseModeView: View {
    @AppStorage(DetailedModel.revisionKey) private var modelRevision = 0
    @EnvironmentObject private var controller: AppController

    var body: some View {
        Form {
            Section {
                Earbuds3DView(state: caseModelState, live: controller.live, model: .chargingCase,
                              family: controller.airPodsFamily,
                              lidOpen: [.openLid, .connecting].contains(controller.caseStatus.stage))
                    .id(modelRevision)
                    // The camera fits its width, so a very wide view would crop the case.
                    .frame(width: 340, height: 220)
                    .frame(maxWidth: .infinity)
                    .background(LinearGradient(colors: [Color(red: 0.07, green: 0.07, blue: 0.12), Color(red: 0.16, green: 0.13, blue: 0.30)],
                                               startPoint: .top, endPoint: .bottom))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .listRowInsets(EdgeInsets())
            }
            Section {
                Picker("Point with", selection: Binding(get: { controller.settings.inputSource },
                                                        set: { controller.setInputSource($0) })) {
                    ForEach(InputSource.allCases) { Text($0.displayName).tag($0) }
                }
                .pickerStyle(.segmented)
                Text("Case mode streams motion from the AirPods sitting in their closed case, so you can hold the case like a remote. Tested on AirPods Pro 2. A session ends about 30 minutes after the lid closes (an AirPods firmware limit); open and close the lid to continue.")
                    .font(.caption).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } header: { Text("Input") }

            Section {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(controller.caseStatus.title).font(.headline)
                        Text(controller.caseStatus.detail).font(.callout).foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                        if controller.caseStatus.stage == .holding {
                            ProgressView(value: controller.caseStatus.holdProgress).frame(maxWidth: 220)
                        }
                        if let step = controller.caseStatus.calibrating {
                            Label(step, systemImage: "scope").foregroundStyle(.blue)
                        }
                        if let tap = controller.caseStatus.learningTap {
                            Label(tap, systemImage: "hand.tap").foregroundStyle(.blue)
                        }
                    }
                    Spacer()
                    StatusBadge(ok: controller.caseStatus.stage == .pointing, okText: "Pointing",
                                badText: controller.caseStatus.active ? "Connecting" : "Off")
                }
                HStack {
                    if controller.caseStatus.active {
                        Button("Disconnect") { controller.disconnectCase() }
                    } else {
                        Button("Connect") { controller.connectCase() }.keyboardShortcut(.defaultAction)
                    }
                    Button("Calibrate directions") { controller.recalibrateCase() }
                        .disabled(!controller.caseStatus.active || controller.caseStatus.stage == .off)
                    Button("Teach my tap") { controller.teachCaseTap() }
                        .disabled(!controller.caseStatus.calibrated)
                }
                Text("Connect: open the lid when asked, close it, set the case down for a moment, then turn it upright. Calibration is three held poses: point at the screen, turn right, tilt up. It's saved, so later connections point straight away.")
                    .font(.caption).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } header: { Text("Connection") }

            Section {
                LabeledSlider(title: "Speed", value: $controller.settings.caseMode.pointer.sensitivity, range: 0.2...4,
                              format: { String(format: "%.1f×", $0) })
                LabeledSlider(title: "Acceleration", value: $controller.settings.caseMode.pointer.acceleration, range: 0...2,
                              format: { String(format: "%.1f", $0) })
                LabeledSlider(title: "Steadiness (dead zone)", value: $controller.settings.caseMode.pointer.deadzone, range: 0...20,
                              format: { String(format: "%.1f°/s", $0) },
                              help: "Turns slower than this don't move the pointer, which removes hand tremor. Raise it if the pointer drifts or shivers while you hold still.")
                LabeledSlider(title: "Smoothing", value: $controller.settings.caseMode.pointer.smoothing, range: 0...0.9,
                              format: { String(format: "%.2f", $0) },
                              help: "Higher is silkier but trails a little more.")
                Toggle("Invert left / right", isOn: $controller.settings.caseMode.pointer.invertHorizontal)
                Toggle("Invert up / down", isOn: $controller.settings.caseMode.pointer.invertVertical)
                LabeledSlider(title: "Scroll speed", value: $controller.settings.caseMode.pointer.scrollSpeed, range: 0.2...4,
                              format: { String(format: "%.1f×", $0) })
                Toggle("Invert scroll direction", isOn: $controller.settings.caseMode.pointer.invertScroll)
            } header: { Text("Case pointer") } footer: {
                Text("The case moves the pointer by how fast you turn it, like a mouse, so it never needs to point at an exact spot. Use Recenter or the dead zone if it wanders.")
                    .font(.caption).foregroundStyle(.secondary)
            }

            Section {
                ForEach([Trigger.caseTap, .caseDoubleTap, .caseTripleTap]) { trigger in
                    ActionPicker(trigger: trigger, action: binding(trigger))
                }
                Toggle("Detect taps on the back of the case", isOn: $controller.settings.caseMode.backTapEnabled)
                ActionPicker(trigger: .caseBackTap, action: binding(.caseBackTap))
                    .disabled(!controller.settings.caseMode.backTapEnabled)
                LabeledSlider(title: "Multi-tap window", value: $controller.settings.caseMode.multiTapWindow, range: 0.15...0.6,
                              format: { String(format: "%.2fs", $0) },
                              help: "How long a tap waits for a second or third. When double and triple taps do nothing, a single tap fires at once.")
                Toggle("Click sound on each tap", isOn: $controller.settings.caseMode.tapSound)
            } header: { Text("Taps") }

            Section {
                Picker("Hold to scroll", selection: $controller.settings.caseMode.scrollHoldKey) {
                    ForEach(HoldKey.allCases) { Text($0.displayName).tag($0) }
                }
                Picker("Hold to drag", selection: $controller.settings.caseMode.dragHoldKey) {
                    ForEach(HoldKey.allCases) { Text($0.displayName).tag($0) }
                }
                Text("While the scroll key is held, the pointer stays put and moving the case scrolls. While the drag key is held, the mouse button stays down, so you can move windows, sliders or select text. Holding ⌘ also turns a tap into a ⌘-click, so pick a key you don't need for that. These keys work in head mode too.")
                    .font(.caption).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } header: { Text("Hold keys") }
        }
        .formStyle(.grouped)
    }

    private var caseModelState: EarbudsState {
        switch controller.caseStatus.stage {
        case .pointing: .live
        case .off, .ready: .idle
        default: .searching
        }
    }

    private func binding(_ trigger: Trigger) -> Binding<PointerAction> {
        Binding(get: { controller.settings.actions[trigger] }, set: { controller.settings.actions[trigger] = $0 })
    }
}
