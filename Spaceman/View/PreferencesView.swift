//
//  PreferencesView.swift
//  Spaceman
//
//  Created by Sasindu Jayasinghe on 23/11/20.
//

import Cocoa
import KeyboardShortcuts
import LaunchAtLogin
import SwiftUI

struct PreferencesView: View {
    private let subItemIndent: CGFloat = 20
    @ObservedObject var tabState: PreferencesTabState
    var onCheckForUpdates: (() -> Void)?

    @AppStorage("iconText") private var iconText = IconText.numbers
    @AppStorage("decorationActive") private var decorationActive = IconStyle.filledRounded
    @AppStorage("decorationInactive") private var decorationInactive = IconStyle.borderedRounded
    @AppStorage("useVariableWidth") private var useVariableWidth = false
    @AppStorage("fontDesign") private var fontDesign = FontDesign.monospaced
    @AppStorage("autoRefreshSpaces") private var autoRefreshSpaces = false
    @AppStorage("autoShrink") private var autoShrink = true
    @AppStorage("iconSize") private var iconSize = IconSize.medium
    @AppStorage("rowLayout") private var rowLayout = RowLayout.singleRow
    @AppStorage("showMissionControl") private var showMissionControl = false
    @AppStorage("showNavArrows") private var showNavArrows = false
    @AppStorage("showHUD") private var showHUD = false
    @AppStorage("hudAlwaysTransparent") private var hudAlwaysTransparent = false
    @AppStorage("hudShowNumber") private var hudShowNumber = true
    @AppStorage("hudShowName") private var hudShowName = false
    @AppStorage("showMissionControlLabels") private var showMissionControlLabels = false
    @AppStorage("areMissionControlLabelsColored") private var areMissionControlLabelsColored = true

    @AppStorage("visibleSpacesMode") private var visibleSpacesMode = VisibleSpacesMode.all
    @AppStorage("neighborRadius") private var neighborRadius = 1
    @AppStorage("showFullscreenSpaces") private var showFullscreenSpaces = true
    @AppStorage("fullscreenNaming") private var fullscreenNaming = FullscreenNaming.complete.rawValue
    @AppStorage("restartNumberingByDisplay") private var restartNumberingByDisplay = false
    @AppStorage("horizontalDirection") private var horizontalDirection = HorizontalDirection.defaultOrder
    @AppStorage("verticalDirection") private var verticalDirection = VerticalDirection.bottomGoesFirst
    @AppStorage("mainDisplayOnly") private var mainDisplayOnly = false

    @StateObject private var prefsVM = PreferencesViewModel()
    @State private var showDisplaysHelp = false
    @State private var showSwitchingHelp = false
    @State private var showAutoShrinkHelp = false
    @FocusState private var focusedSpaceKey: String?

    // MARK: - Main Body
    var body: some View {
        preferencePanes
            .onAppear(perform: prefsVM.loadData)
            .onReceive(NotificationCenter.default.publisher(
                for: NSNotification.Name("ActiveSpacesChanged"))
            ) { _ in
                prefsVM.loadData()
            }
    }

    // MARK: - Preference Panes
    private var preferencePanes: some View {
        VStack(spacing: 0) {
            // Tab content
            Group {
                if tabState.selectedTab == 0 {
                    VStack(alignment: .leading, spacing: 0) {
                        generalPane
                        Divider()
                            .padding(.horizontal)
                        menuPane
                        Divider()
                            .padding(.horizontal)
                        backupRestorePane
                    }
                } else if tabState.selectedTab == 1 {
                    appearancePane
                } else if tabState.selectedTab == 2 {
                    spacesPane
                } else if tabState.selectedTab == 3 {
                    switchingPane
                } else if tabState.selectedTab == 4 {
                    displaysPane
                } else {
                    aboutPane
                }
            }
        }
        .frame(minWidth: Constants.minPreferencesWidth)
        .padding(.bottom, 20)
        .background(
            Group {
                Button("") { tabState.selectedTab = 0 }
                    .keyboardShortcut("1", modifiers: .command)
                    .hidden()
                Button("") { tabState.selectedTab = 1 }
                    .keyboardShortcut("2", modifiers: .command)
                    .hidden()
                Button("") { tabState.selectedTab = 2 }
                    .keyboardShortcut("3", modifiers: .command)
                    .hidden()
                Button("") { tabState.selectedTab = 3 }
                    .keyboardShortcut("4", modifiers: .command)
                    .hidden()
                Button("") { tabState.selectedTab = 4 }
                    .keyboardShortcut("5", modifiers: .command)
                    .hidden()
                Button("") { tabState.selectedTab = 5 }
                    .keyboardShortcut("6", modifiers: .command)
                    .hidden()
            }
        )
        .onChange(of: tabState.selectedTab) { _ in
            NotificationCenter.default.post(
                name: NSNotification.Name("PreferencesTabChanged"),
                object: nil)
        }
    }

    // MARK: - General pane
    private var generalPane: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("General")
                .font(.title2)
                .fontWeight(.semibold)
                .padding(.bottom, 12)
            LaunchAtLogin.Toggle { Text("Launch Spaceman at login") }
                .padding(.bottom, 8)
            Toggle("Refresh spaces in background", isOn: $autoRefreshSpaces)
                .padding(.bottom, 6)
            refreshShortcutRecorder
            quickRenameShortcutRecorder
            preferencesShortcutRecorder
        }
        .padding()
    }

    // MARK: - Displays pane
    private var displaysPane: some View {
        let hasMultipleDisplays = NSScreen.screens.count > 1
        return VStack(alignment: .leading, spacing: 10) {
            Text("Displays")
                .font(.title2)
                .fontWeight(.semibold)
                .padding(.bottom, 4)

            Toggle("Restart space numbering by display", isOn: $restartNumberingByDisplay)
                .disabled(!hasMultipleDisplays)
            Toggle("Show main display only", isOn: $mainDisplayOnly)
                .disabled(!hasMultipleDisplays)
            HStack(alignment: .top) {
                Text("When displays are side by side")
                    .foregroundColor(hasMultipleDisplays ? .primary : .secondary)
                    .frame(width: 200, alignment: .leading)
                Picker("", selection: $horizontalDirection) {
                    Text("Use macOS order").tag(HorizontalDirection.defaultOrder)
                    Text("Reverse macOS order").tag(HorizontalDirection.reverseOrder)
                }
                .pickerStyle(.radioGroup)
                .disabled(!hasMultipleDisplays)
                .fixedSize()
            }

            HStack(alignment: .top) {
                Text("When displays are stacked")
                    .foregroundColor(hasMultipleDisplays ? .primary : .secondary)
                    .frame(width: 200, alignment: .leading)
                Picker("", selection: $verticalDirection) {
                    Text("Use macOS order").tag(VerticalDirection.defaultOrder)
                    Text("Show top display first").tag(VerticalDirection.topGoesFirst)
                    Text("Show bottom display first").tag(VerticalDirection.bottomGoesFirst)
                }
                .pickerStyle(.radioGroup)
                .disabled(!hasMultipleDisplays)
                .fixedSize()
            }

            HStack(spacing: 12) {
                Button {
                    openDisplaysSettings()
                } label: {
                    Text("Open System Settings → Displays…")
                }
                Button {
                    showDisplaysHelp.toggle()
                } label: {
                    Image(systemName: "info.circle")
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
                .popover(isPresented: $showDisplaysHelp, arrowEdge: .trailing) {
                    Text("""
                        If the display order seems erratic, please pay close \
                        attention to the horizontal alignment in \
                        System Settings → Displays → Arrange.
                        """)
                    .padding()
                    .frame(width: 240)
                }
            }
            .padding(.top)
        }
        .padding()
        .onChange(of: mainDisplayOnly) { _ in
            postSettingsChanged()
        }
        .onChange(of: restartNumberingByDisplay) { _ in
            postSettingsChanged()
        }
        .onChange(of: horizontalDirection) { _ in
            postSettingsChanged()
        }
        .onChange(of: verticalDirection) { _ in
            postSettingsChanged()
        }
    }

    // MARK: - About pane
    private var aboutPane: some View {
        HStack(alignment: .top, spacing: 16) {
            Image(nsImage: NSImage(named: "AppIcon") ?? NSImage())
                .resizable()
                .scaledToFit()
                .frame(width: 96, height: 96)
            VStack(alignment: .leading, spacing: 6) {
                Text("Spaceman")
                    .font(.title2)
                    .fontWeight(.semibold)
                Text("Version \(Constants.AppInfo.appVersion ?? "?")")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                VStack(alignment: .leading, spacing: 0) {
                    Text(verbatim: "© 2020-2023 Sasindu Jayasinghe")
                    Text(verbatim: "© 2024-2026 René Uittenbogaard")
                }
                .font(.subheadline)
                .foregroundColor(.secondary)
                Button {
                    onCheckForUpdates?()
                } label: {
                    Text("Check for Updates…")
                }
                .padding(.top, 4)
                HStack(spacing: 4) {
                    Button {
                        NSWorkspace.shared.open(
                            Constants.AppInfo.repo)
                    } label: {
                        Text("Documentation")
                            .font(.callout)
                    }
                    .buttonStyle(LinkButtonStyle())
                    .onHover { hovering in
                        if hovering {
                            NSCursor.pointingHand.push()
                        } else {
                            NSCursor.pop()
                        }
                    }
                    Text("·").font(.callout)
                        .foregroundColor(.secondary)
                    Button {
                        NSWorkspace.shared.open(
                            Constants.AppInfo.website)
                    } label: {
                        Text("Website").font(.callout)
                    }
                    .buttonStyle(LinkButtonStyle())
                    .onHover { hovering in
                        if hovering {
                            NSCursor.pointingHand.push()
                        } else {
                            NSCursor.pop()
                        }
                    }
                }
                .padding(.top, 4)
            }
        }
        .padding(30)
        .padding(.horizontal)
    }

    // MARK: - Backup / Restore pane
    private var backupRestorePane: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Backup")
                .font(.title2)
                .fontWeight(.semibold)
            HStack(spacing: 12) {
                Button("Backup Preferences") {
                    prefsVM.backupPreferences()
                }
                if let message = prefsVM.backupStatusMessage {
                    Text(message)
                        .font(.subheadline)
                        .foregroundColor(prefsVM.backupStatusIsError ? .red : .green)
                }
            }
            HStack(spacing: 12) {
                Button("Restore Preferences") {
                    prefsVM.restorePreferences()
                }
                .disabled(prefsVM.lastBackupDate == nil)
                if let message = prefsVM.restoreStatusMessage {
                    Text(message)
                        .font(.subheadline)
                        .foregroundColor(prefsVM.restoreStatusIsError ? .red : .green)
                } else if let date = prefsVM.lastBackupDate {
                    Text("Last backup: \(date, style: .date) \(date, style: .time)")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                } else {
                    Text("No backup found")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
            }
            .padding(.bottom)
        }
        .padding()
    }

    // MARK: - Spaces pane
    private var spacesPane: some View {
        VStack(alignment: .leading) {
            HStack {
                Text("Spaces")
                    .font(.title2)
                    .fontWeight(.semibold)
                Spacer()
                if prefsVM.spaceNamesDict.values.contains(where: { $0.colorHex != nil }) {
                    HStack(spacing: 4) {
                        Text("Clear all colors")
                            .font(.callout)
                            .foregroundColor(.secondary)
                        Button {
                            prefsVM.removeAllColors()
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                                NotificationCenter.default.post(
                                    name: settingsChangedName,
                                    object: nil)
                            }
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(.secondary)
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }
            }
            // The Space names are always shown in the menu, therefore:
            // allow editing even if icon style does not include names
            spaceNameListEditor
        }
        .padding()
    }

    // MARK: - Appearance pane
    private var appearancePane: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Appearance")
                .font(.title2)
                .fontWeight(.semibold)
            iconSizePicker
            iconWidthPicker
            spacesStylePicker
            fontDesignPicker
            activeIconStylePicker
            inactiveIconStylePicker
            if iconText == .noText && decorationActive.isNoDecoration && decorationInactive.isNoDecoration {
                HStack(spacing: 4) {
                    Image(systemName: "exclamationmark.triangle.fill")
                    Text("Icons will be invisible with these settings.")
                }
                .font(.subheadline)
                .foregroundColor(.orange)
                .frame(maxWidth: .infinity, alignment: .trailing)
            } else if decorationActive == decorationInactive {
                Text("Inactive icons will be dimmed for visual distinctness.")
                .font(.subheadline)
                .frame(maxWidth: .infinity, alignment: .trailing)
            }
            Divider()
                .padding(.vertical, 2)
            rowLayoutPicker
            spacesShownPicker
            Divider()
                .padding(.vertical, 2)
            Toggle("Show fullscreen spaces", isOn: $showFullscreenSpaces)
            fullscreenNamingPicker
                .disabled(!showFullscreenSpaces)
            Toggle("Show Mission Control button", isOn: $showMissionControl)
                .padding(.bottom, 2)
            Toggle("Show navigation arrows", isOn: $showNavArrows)
                .padding(.bottom, 2)
            HStack {
                Toggle("Auto-shrink when there is shortage of space", isOn: $autoShrink)
                Button {
                    showAutoShrinkHelp.toggle()
                } label: {
                    Image(systemName: "info.circle")
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
                .popover(isPresented: $showAutoShrinkHelp, arrowEdge: .trailing) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("""
                            Spaceman will attempt to unshrink the menu bar icon \
                            when you switch spaces, or trigger a manual refresh.
                            """)
                        Text("When switching spaces, the icon may blink briefly.")
                    }
                    .padding()
                    .frame(width: 300)
                }
            }
        }
        .padding()
        .onChange(of: autoShrink) { _ in
            postSettingsChanged()
        }
        .onChange(of: visibleSpacesMode) { _ in
            postSettingsChanged()
        }
        .onChange(of: showFullscreenSpaces) { _ in
            postSettingsChanged()
        }
        .onChange(of: fullscreenNaming) { _ in
            postSettingsChanged()
        }
        .onChange(of: showMissionControl) { _ in
            postSettingsChanged()
        }
        .onChange(of: showNavArrows) { _ in
            postSettingsChanged()
        }
    }

    // MARK: - Menu pane
    @AppStorage("spaceDisplayMode") private var spaceDisplayMode = SpaceDisplayMode.list
    @AppStorage("gridColumns") private var gridColumns: Int = 3

    private var menuPane: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("Menu")
                .font(.title2)
                .fontWeight(.semibold)
                .padding(.bottom, 12)
            HStack {
                Text("Display spaces in menu as")
                Spacer()
                Picker("", selection: $spaceDisplayMode) {
                    Text("List").tag(SpaceDisplayMode.list)
                    Text("Grid").tag(SpaceDisplayMode.grid)
                }
                .pickerStyle(.segmented)
                .fixedSize()
            }
            .padding(.bottom, 8)
            HStack {
                Text("Nr. of columns in grid")
                    .foregroundColor(spaceDisplayMode == .grid ? .primary : .secondary)
                    .fixedSize(horizontal: false, vertical: true)
                Slider(value: Binding(
                    get: { Double(gridColumns) },
                    set: { gridColumns = max(1, Int($0)) }
                ), in: 1...Double(max(2, prefsVM.spaceNamesDict.count)), step: 1)
                    .disabled(spaceDisplayMode != .grid)
                    .padding(.horizontal, 5)
                Text("\(gridColumns)")
                    .monospacedDigit()
                    .foregroundColor(spaceDisplayMode == .grid ? .primary : .secondary)
                    .frame(width: 18, alignment: .trailing)
            }
            .padding(.leading, subItemIndent)
        }
        .padding()
    }

    // MARK: - Switching pane
    @AppStorage("switchingMode") private var switchingMode = SwitchingMode.smooth.rawValue

    private var isGestureMode: Bool {
        switchingMode != SwitchingMode.smooth.rawValue
    }

    private var switchingPane: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Switching Spaces")
                .font(.title2)
                .fontWeight(.semibold)
            Picker("", selection: $switchingMode) {
                Text("Use smooth transitions")
                    .tag(SwitchingMode.smooth.rawValue)
                Text("Use fast animations (same display only)")
                    .tag(SwitchingMode.fast.rawValue)
                Text("Use instant switching (same display only)")
                    .tag(SwitchingMode.instant.rawValue)
            }
            .pickerStyle(.radioGroup)
            .labelsHidden()
            .padding(.bottom, 6)
            VStack(alignment: .leading, spacing: 2) {
                switchUpShortcutRecorder
                switchDownShortcutRecorder
                switchBackShortcutRecorder
            }
            .padding(.bottom, 6)
            HStack(spacing: 8) {
                Button {
                    openMissionControlShortcuts()
                } label: {
                    Text("Open System Settings → Mission Control Shortcuts…")
                }
                Button {
                    showSwitchingHelp.toggle()
                } label: {
                    Image(systemName: "info.circle")
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
                .popover(isPresented: $showSwitchingHelp, arrowEdge: .trailing) {
                    Text("""
                        Spaceman reads the Mission Control keyboard shortcuts directly \
                        from your system settings. To change them, use this button.
                        """)
                    .padding()
                    .frame(width: 240)
                }
            }
            .padding(.bottom, 2)
            Divider()
                .padding(.vertical, 2)
                .padding(.horizontal, 2)
            Toggle("Show HUD when switching spaces", isOn: $showHUD)
            Toggle("Always transparent", isOn: $hudAlwaysTransparent)
                .padding(.leading, subItemIndent)
                .disabled(!showHUD)
            Toggle("Show space numbers", isOn: $hudShowNumber)
                .padding(.leading, subItemIndent)
                .disabled(!showHUD)
            Divider()
                .padding(.vertical, 2)
                .padding(.horizontal, 2)
            Text("Mission Control")
                .font(.title2)
                .fontWeight(.semibold)
                .padding(.top, 4)
            Toggle("Show space names in Mission Control", isOn: $showMissionControlLabels)
            Toggle("Use color", isOn: $areMissionControlLabelsColored)
                .padding(.leading, subItemIndent)
                .disabled(!showMissionControlLabels)
        }
        .padding([.top, .bottom, .trailing])
        .padding(.leading, 16)
    }

    // MARK: - Refresh Shortcut Recorder
    private var refreshShortcutRecorder: some View {
        HStack {
            Text("Shortcut for manual refresh")
            Spacer()
            KeyboardShortcuts.Recorder(for: .refresh)
        }
    }

    // MARK: - Preferences Shortcut Recorder
    private var preferencesShortcutRecorder: some View {
        HStack {
            Text("Shortcut to open preferences window")
            Spacer()
            KeyboardShortcuts.Recorder(for: .preferences)
        }
    }

    // MARK: - Quick Rename Shortcut Recorder
    private var quickRenameShortcutRecorder: some View {
        HStack {
            Text("Shortcut to rename current space")
            Spacer()
            KeyboardShortcuts.Recorder(for: .quickRename)
        }
    }

    // MARK: - Switch Up Shortcut Recorder
    private var switchUpShortcutRecorder: some View {
        HStack {
            Text("Shortcut to switch to space above")
            Spacer()
            KeyboardShortcuts.Recorder(for: .switchUp)
        }
    }

    // MARK: - Switch Down Shortcut Recorder
    private var switchDownShortcutRecorder: some View {
        HStack {
            Text("Shortcut to switch to space below")
            Spacer()
            KeyboardShortcuts.Recorder(for: .switchDown)
        }
    }

    // MARK: - Switch Back Shortcut Recorder
    private var switchBackShortcutRecorder: some View {
        HStack {
            Text("Shortcut to switch to previous space")
            Spacer()
            KeyboardShortcuts.Recorder(for: .switchBack)
        }
    }

    // MARK: - Icon Size Picker
    private var iconSizePicker: some View {
        let availableSizes = rowLayout.isTwoRows
            ? Array(Constants.sizesTwoRows.keys).sorted { $0.rawValue < $1.rawValue }
            : Array(IconSize.allCases)
        return HStack(spacing: 12) {
            Text("Icon size")
            Spacer()
            Picker("", selection: $iconSize) {
                ForEach(availableSizes, id: \.self) { mode in
                    Text(mode.menuLabel).tag(mode)
                }
            }
            .fixedSize()
        }
        .onChange(of: iconSize) { _ in
            postSettingsChanged()
        }
    }

    // MARK: - Row Layout Picker
    private var rowLayoutPicker: some View {
        HStack(spacing: 12) {
            Text("Rows")
                .fixedSize()
            Spacer(minLength: 8)
            HStack(spacing: 1) {
                ForEach(RowLayout.allCases, id: \.self) { layout in
                    let isSelected = rowLayout == layout
                    Button(layout.pickerLabel) {
                        rowLayout = layout
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(isSelected ? Color.accentColor : Color.gray.opacity(0.2))
                    .foregroundColor(isSelected ? .white : .primary)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 6))
        }
        .onChange(of: rowLayout) { newValue in
            if newValue.isTwoRows {
                iconSize = Constants.nearestTwoRowIconSize(for: iconSize)
            }
            postSettingsChanged()
        }
    }

    // MARK: - Style Pickers
    private var spacesStylePicker: some View {
        HStack(spacing: 12) {
            Text("Icon text")
            Spacer()
            Picker("", selection: $iconText) {
                Text("No text").tag(IconText.noText)
                Text("Numbers").tag(IconText.numbers)
                Text("Names").tag(IconText.names)
                Text("Numbers and names").tag(IconText.numbersAndNames)
            }
            .fixedSize()
        }
        .onChange(of: iconText) { _ in
            postSettingsChanged()
        }
    }

    private var fontDesignPicker: some View {
        HStack(spacing: 12) {
            Text("Font")
                .fixedSize()
                .foregroundColor(iconText != .noText ? .primary : .secondary)
                .padding(.leading, subItemIndent)
            Spacer(minLength: 8)
            Picker("", selection: $fontDesign) {
                ForEach(FontDesign.allCases, id: \.self) { design in
                    Text(design.menuLabel).tag(design)
                }
            }
            .fixedSize()
        }
        .disabled(iconText == .noText)
        .onChange(of: fontDesign) { _ in
            postSettingsChanged()
        }
    }

    // MARK: - IconStyle Pickers
    private var activeIconStylePicker: some View {
        HStack(spacing: 12) {
            Text("Active style")
            Spacer()
            Picker("", selection: $decorationActive) {
                ForEach(IconStyle.allCases, id: \.self) { decoration in
                    Text(decoration.menuLabel).tag(decoration)
                }
            }
            .fixedSize()
        }
        .onChange(of: decorationActive) { _ in
            postSettingsChanged()
        }
    }

    private var inactiveIconStylePicker: some View {
        HStack(spacing: 12) {
            Text("Inactive style")
            Spacer()
            Picker("", selection: $decorationInactive) {
                ForEach(IconStyle.allCases, id: \.self) { decoration in
                    Text(decoration.menuLabel).tag(decoration)
                }
            }
            .fixedSize()
        }
        .onChange(of: decorationInactive) { _ in
            postSettingsChanged()
        }
    }

    // MARK: - Icon Width Picker
    private var iconWidthPicker: some View {
        HStack(spacing: 12) {
            Text("Icon width")
                .padding(.leading, subItemIndent)
            Spacer()
            Picker("", selection: $useVariableWidth) {
                Text("Roughly equal").tag(false)
                Text("Variable").tag(true)
            }
            .pickerStyle(.segmented)
            .fixedSize()
        }
        .onChange(of: useVariableWidth) { _ in
            postSettingsChanged()
        }
    }

    // MARK: - Space Name List Editor
    /// Move the cursor to the next (or, with `backwards`, the previous) space name field, wrapping around.
    private func focusAdjacentSpaceName(from key: String, backwards: Bool) {
        let keys = prefsVM.sortedSpaceNamesDict.map { $0.key }
        guard let index = keys.firstIndex(of: key) else { return }
        let step = backwards ? keys.count - 1 : 1
        focusedSpaceKey = keys[(index + step) % keys.count]
    }

    private var spaceNameListEditor: some View {
        VStack(alignment: .leading, spacing: 6) {
            if prefsVM.sortedSpaceNamesDict.isEmpty {
                Text("No spaces detected yet.")
                    .foregroundColor(.secondary)
            } else {
                // Show a text field per space entry (keyed to avoid index issues during updates)
                ForEach(prefsVM.sortedSpaceNamesDict, id: \.key) { entry in
                    let info = entry.value
                    let sbd = info.spaceLabel
                    let displayIndex = info.currentDisplayIndex ?? 1
                    let spacePart: String = sbd.hasPrefix("F")
                        ? "Full Screen " + String(Int(sbd.dropFirst()) ?? 0)
                        : "Space \(sbd)"
                    let hasMultipleDisplays = NSScreen.screens.count > 1
                    let label = hasMultipleDisplays ? "Display \(displayIndex)  \(spacePart)" : spacePart
                    let leftMargin = 40
                    let labelWidth = hasMultipleDisplays ? 150 : 80

                    HStack(spacing: 8) {
                        Text(label)
                            .frame(width: CGFloat(labelWidth), alignment: .leading)
                            .padding(.leading, CGFloat(leftMargin))
                            .foregroundColor(.secondary)
                        TextField(
                            "Name",
                            text: Binding(
                                get: { entry.value.spaceName },
                                set: { newVal in
                                    let trimmed = String(newVal.drop(while: { $0.isWhitespace }))
                                    prefsVM.updateSpace(for: entry.key, to: trimmed)
                                    prefsVM.persistChanges(for: entry.key)
                                    NotificationCenter.default.post(
                                        name: settingsChangedName,
                                        object: nil)
                                }
                            )
                        )
                        .frame(alignment: .trailing)
                        .textFieldStyle(.roundedBorder)
                        .focused($focusedSpaceKey, equals: entry.key)
                        .onSubmit {
                            let isShiftDown = NSApp.currentEvent?.modifierFlags.contains(.shift) ?? false
                            focusAdjacentSpaceName(from: entry.key, backwards: isShiftDown)
                        }

                        // Color picker
                        ColorWellView(
                            selectedColor: Binding(
                                get: {
                                    // Read from live spaceNamesDict, not the snapshot
                                    if let currentInfo = prefsVM.spaceNamesDict[entry.key],
                                       let hexString = currentInfo.colorHex {
                                        return NSColor.fromHex(hexString)
                                    }
                                    return nil
                                },
                                set: { _ in }
                            ),
                            onColorChange: { newColor in
                                prefsVM.updateSpaceColor(for: entry.key, to: newColor)
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                                    NotificationCenter.default.post(
                                        name: settingsChangedName,
                                        object: nil)
                                }
                            }
                        )
                        .frame(width: 35, height: 24)

                        // Clear color button (or invisible placeholder for alignment)
                        if prefsVM.spaceNamesDict[entry.key]?.colorHex != nil {
                            Button {
                                prefsVM.updateSpaceColor(for: entry.key, to: nil)
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                                    NotificationCenter.default.post(
                                        name: settingsChangedName,
                                        object: nil)
                                }
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundColor(.secondary)
                            }
                            .buttonStyle(PlainButtonStyle())
                            .help("Clear color")
                        } else {
                            // Invisible placeholder for alignment
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(.clear)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Fullscreen naming picker
    private var fullscreenNamingPicker: some View {
        HStack(spacing: 12) {
            Text("Use App Name")
                .fixedSize()
                .layoutPriority(1)
                .foregroundColor(showFullscreenSpaces ? .primary : .secondary)
            Spacer()
            HStack(spacing: 1) {
                ForEach(FullscreenNaming.allCases, id: \.self) { mode in
                    let isSelected = fullscreenNaming == mode.rawValue
                    Button(mode.pickerLabel) {
                        fullscreenNaming = mode.rawValue
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(isSelected ? Color.accentColor : Color.gray.opacity(0.2))
                    .foregroundColor(isSelected ? .white : .primary)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 6))
            .opacity(showFullscreenSpaces ? 1.0 : 0.5)
        }
        .padding(.leading, subItemIndent)
        .padding(.bottom, 2)
    }

    // MARK: - Spaces shown picker
    private var spacesShownPicker: some View {
        return VStack(alignment: .leading) {
            HStack(spacing: 12) {
                Text("Spaces shown")
                    .fixedSize()
                    .layoutPriority(1)
                Spacer()
                HStack(spacing: 1) {
                    ForEach(VisibleSpacesMode.allCases, id: \.self) { mode in
                        let isSelected = visibleSpacesMode == mode
                        Button(mode.pickerLabel) {
                            visibleSpacesMode = mode
                        }
                        .buttonStyle(.plain)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(isSelected ? Color.accentColor : Color.gray.opacity(0.2))
                        .foregroundColor(isSelected ? .white : .primary)
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 6))
            }
            Stepper(value: $neighborRadius, in: 1...3) {
                Text("Nearby range: ±\(neighborRadius)")
                    .foregroundColor(visibleSpacesMode == .neighbors ? .primary : .secondary)
                    .padding(.leading, subItemIndent)
            }
            .disabled(visibleSpacesMode != .neighbors)
            .onChange(of: neighborRadius) { _ in
                postSettingsChanged()
            }
        }
    }
}

// MARK: - Open Displays Settings
/// Opens the macOS Displays settings (macOS 11+).
func openDisplaysSettings() {
    openSettings(candidates: [
        "x-apple.systempreferences:com.apple.Displays-Settings.extension", // Ventura/Sequoia/Tahoe
        "x-apple.systempreferences:com.apple.preference.displays",         // Big Sur/Monterey
        "/System/Library/PreferencePanes/Displays.prefPane"                // Fallback
    ])
}

// MARK: - Open Keyboard Shortcuts Settings
/// Opens the Mission Control Shortcuts settings (best-effort, macOS 11+).
/// Tries Keyboard > Shortcuts first, then Ventura-style Keyboard settings,
/// then the old Mission Control pane, then prefPane file fallbacks.
func openMissionControlShortcuts() {
    openSettings(candidates: [
        // Works broadly (Monterey/Ventura/Sonoma/Sequoia): Keyboard > Shortcuts
        "x-apple.systempreferences:com.apple.preference.keyboard?Shortcuts",
        // Ventura+/Tahoe new-style Keyboard settings with Shortcuts anchor (can be finicky on some builds)
        "x-apple.systempreferences:com.apple.Keyboard-Settings.extension?Shortcuts",
        // Older direct Mission Control pane (not the shortcuts list, but relevant)
        "x-apple.systempreferences:com.apple.preference.expose",
        // File-path fallbacks
        "/System/Library/PreferencePanes/Keyboard.prefPane",
        "/System/Library/PreferencePanes/Expose.prefPane"
    ])
}

// MARK: - Open System Settings
/// Tries modern URL, then legacy URL, then the prefPane path — all via /usr/bin/open.
/// Intentionally ignores failures; best-effort launch only.
func openSettings(candidates: [String]) {
    for target in candidates {
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/usr/bin/open")
        proc.arguments = [target]
        do {
            try proc.run()
            break
        } catch {
            // Try the next candidate
            continue
        }
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        PreferencesView(tabState: PreferencesTabState())
    }
}
