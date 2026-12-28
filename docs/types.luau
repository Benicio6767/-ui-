--!strict
-- NExisUI v3.12.2 | Developer API type reference.
-- This module exports types only. Require the actual NExisUI module for runtime.
-- local Types = require(path.To.Types)
-- local NExisUI: Types.Module = require(path.To.NExisUI) :: any
-- Source-indexed advanced methods use broad types on purpose.
export type AnyTable = {[any]: any}
export type Callback = (...any) -> ...any
export type WindowOptions = {
    name: string?, title: string?, size: Vector2?, theme: string?,
    density: string?, appearance: (string | AnyTable)?, intro: (boolean | AnyTable)?,
    motion: (boolean | string | AnyTable)?, motionEntrance: boolean?,
    animations: boolean?, fontScale: number?, minimizeKey: EnumItem?,
    tooltips: (boolean | AnyTable)?, persistence: (boolean | PersistenceOptions)?,
    parent: Instance?, isolatedGui: boolean?, protectGui: boolean?,
    replaceExisting: boolean?, buttonWidthMode: ("Fit" | "Fill")?,
    visualPriority: boolean?, priorityButton: boolean?, priorityOrder: number?,
    iconProvider: AnyTable?, iconPack: string?, iconsEnabled: boolean?,
    iconSize: number?, latestVersion: VersionProvider?,
    stackTabDrag: boolean?, dockSnapDistance: number?,
    [string]: any,
}
export type ManagerOptions = {name: string?, theme: string?, density: string?, displayOrder: number?, intro: boolean?, [string]: any}
export type TabOptions = {pinned: boolean?, icon: string?}
export type TabOptionsOrBoolean = TabOptions | boolean
export type GroupOptions = {pinned: boolean?, icon: string?, expanded: boolean?}
export type DockOptions = {
    id: string?, side: ("left" | "right" | "center" | "top" | "bottom" | "floating")?,
    width: number?, height: number?, x: number?, y: number?, icon: string?,
    maxDockHeight: number?, minDockHeight: number?, external: AnyTable?,
    [string]: any,
}
export type CustomWindowOptions = {
    Title: string?, Id: string?, Tab: (Tab | string)?, Side: string?,
    Width: number?, Height: number?, X: number?, Y: number?, Icon: string?,
    Native: boolean?, Detached: boolean?, TitleBar: boolean?, Border: boolean?,
    Background: boolean?, Draggable: boolean?, Dockable: boolean?, Resizable: boolean?,
    ContentProperties: AnyTable?, [string]: any,
}
export type ButtonStyle = {
    Variant: string?, Icon: string?, Align: ("Left" | "Center" | "Right")?,
    Width: (number | "Fit" | "Fill")?, MinWidth: number?, MaxWidth: number?,
    Height: number?, HorizontalPadding: number?, [string]: any,
}
export type ButtonStyleOrString = ButtonStyle | string
export type MenuEntry = {
    text: string?, label: string?, icon: string?, shortcut: string?,
    heading: string?, separator: boolean?, disabled: (boolean | (() -> boolean))?,
    checked: (boolean | (() -> boolean))?, radio: boolean?,
    keepOpen: boolean?, danger: boolean?, callback: Callback?, onChange: Callback?,
    children: (MenuEntries | (() -> MenuEntries))?, [string]: any,
}
export type MenuEntries = {MenuEntry}
export type MenuProvider = MenuEntries | Callback
export type NotificationOptions = {
    Title: string?, Message: string?, Text: string?, Type: ("info" | "success" | "warning" | "error")?,
    Kind: string?, Duration: number?, Icon: string?,
}
export type NotificationMessage = string | NotificationOptions
export type PersistenceOptions = {
    Namespace: string?, Profile: string?, AutoSave: boolean?, Debounce: number?,
    MemoryOnly: boolean?, StartFresh: boolean?,
}
export type LoadOptions = {Silent: boolean?, [string]: any}
export type StorageStatus = {
    available: boolean, mode: "file" | "memory", namespace: string,
    fileCount: number, lastError: string, Enabled: boolean?,
    Backend: ("File" | "Memory")?, Profile: string?, AutoSave: boolean?,
    AwaitingLoad: boolean?, Dirty: boolean?, profileCount: number?, blocked: boolean?,
    [string]: any,
}
export type WindowRect = {x: number, y: number, w: number, h: number}
export type TabOrString = Tab | string
export type AppearanceOrString = AnyTable | string
export type VersionProvider = string | (() -> string)
export type UIOrFalse = UI | false

export type Animation = {
    Cancel: (self: any, ...any) -> ...any,
    Finish: (self: any, ...any) -> ...any,
    GetState: (self: any, ...any) -> ...any,
    Pause: (self: any, ...any) -> ...any,
    Resume: (self: any, ...any) -> ...any,
}

export type BooleanControl = {
    Row: GuiObject,
    Button: TextButton,
    Label: TextLabel,
    Get: (self: any) -> boolean,
    Set: (self: any, value: boolean, silent: boolean?) -> BooleanControl,
    [string]: any, -- controller may have additional members
}

export type Chart = {
    Clear: (self: any, ...any) -> ...any,
    Destroy: (self: any, ...any) -> ...any,
    GetBounds: (self: any, ...any) -> ...any,
    GetSeries: (self: any, ...any) -> ...any,
    HitTest: (self: any, ...any) -> ...any,
    Push: (self: any, ...any) -> ...any,
    Refresh: (self: any, ...any) -> ...any,
    SetData: (self: any, ...any) -> ...any,
    SetOptions: (self: any, ...any) -> ...any,
    SetRenderer: (self: any, ...any) -> ...any,
    SetSeries: (self: any, ...any) -> ...any,
    SetSeriesVisible: (self: any, ...any) -> ...any,
    SetType: (self: any, ...any) -> ...any,
}

export type CheckboxControl = {
    Get: (self: any) -> any,
    Set: (self: any, value: any, silent: boolean?) -> CheckboxControl,
    SetEnabled: (self: any, value: boolean) -> CheckboxControl,
    [string]: any, -- controller may have additional members
}

export type ChoiceControl = {
    Get: (self: any) -> any,
    Set: (self: any, value: any, silent: boolean?) -> ChoiceControl,
    SetEnabled: (self: any, value: boolean) -> ChoiceControl,
    [string]: any, -- controller may have additional members
}

export type ColorControl = {
    Row: GuiObject,
    Button: TextButton,
    Hex: TextBox,
    Close: (self: any, reason: string?) -> any,
    Destroy: (self: any) -> any,
    Get: (self: any) -> (Color3, number),
    GetFavorites: (self: any) -> AnyTable,
    GetHex: (self: any, includeAlpha: boolean?) -> string,
    GetRecent: (self: any) -> AnyTable,
    IsOpen: (self: any) -> boolean,
    Open: (self: any) -> any,
    Randomize: (self: any, silent: boolean?) -> ColorControl,
    RemoveFavorite: (self: any, index: number) -> boolean,
    Reset: (self: any, silent: boolean?) -> ColorControl,
    SaveFavorite: (self: any) -> ColorControl,
    Set: (self: any, color: Color3, silent: boolean?, preserveRainbow: boolean?) -> ColorControl,
    SetEnabled: (self: any, value: boolean) -> ColorControl,
    SetHSV: (self: any, h: number, s: number, v: number, silent: boolean?) -> ColorControl,
    SetHex: (self: any, hex: string, silent: boolean?) -> any,
    SetMode: (self: any, mode: string) -> any,
    SetRGB: (self: any, r: number, g: number, b: number, silent: boolean?) -> ColorControl,
    SetRainbow: (self: any, enabled: boolean, period: number?) -> any,
    SetTransparency: (self: any, value: number, silent: boolean?) -> ColorControl,
    Toggle: (self: any) -> ColorControl,
    [string]: any, -- controller may have additional members
}

export type ComboBoxControl = {
    Box: TextBox,
    Input: TextBox,
    Button: TextButton,
    Row: GuiObject,
    Close: (self: any) -> ComboBoxControl,
    Get: (self: any) -> string,
    IsOpen: (self: any) -> boolean,
    Open: (self: any, query: string?) -> ComboBoxControl,
    Set: (self: any, value: string, silent: boolean?) -> ComboBoxControl,
    SetEnabled: (self: any, value: boolean) -> ComboBoxControl,
    SetOptions: (self: any, values: AnyTable) -> ComboBoxControl,
    [string]: any, -- controller may have additional members
}

export type Component = {
    Destroy: (self: any, ...any) -> ...any,
    GetProps: (self: any, ...any) -> ...any,
    GetRoot: (self: any, ...any) -> ...any,
    GetValue: (self: any, ...any) -> ...any,
    SetProps: (self: any, ...any) -> ...any,
    Update: (self: any, ...any) -> ...any,
}

export type ComponentContext = {
    Animate: (self: any, ...any) -> ...any,
    BindState: (self: any, ...any) -> ...any,
    Button: (self: any, ...any) -> ...any,
    Chart: (self: any, ...any) -> ...any,
    Component: (self: any, ...any) -> ...any,
    Connect: (self: any, ...any) -> ...any,
    ContextMenu: (self: any, ...any) -> ...any,
    Create: (self: any, ...any) -> ...any,
    DrawList: (self: any, ...any) -> ...any,
    Emit: (self: any, ...any) -> ...any,
    Frame: (self: any, ...any) -> ...any,
    GetRoot: (self: any, ...any) -> ...any,
    GetUI: (self: any, ...any) -> ...any,
    Icon: (self: any, ...any) -> ...any,
    Image: (self: any, ...any) -> ...any,
    Interact: (self: any, ...any) -> ...any,
    Layout: (self: any, ...any) -> ...any,
    On: (self: any, ...any) -> ...any,
    OnCleanup: (self: any, ...any) -> ...any,
    Paint: (self: any, ...any) -> ...any,
    ScheduleUpdate: (self: any, ...any) -> ...any,
    Scope: (self: any, ...any) -> ...any,
    State: (self: any, ...any) -> ...any,
    Style: (self: any, ...any) -> ...any,
    Text: (self: any, ...any) -> ...any,
    Token: (self: any, ...any) -> ...any,
}

export type ContextMenuHandle = {
    Close: (self: any, ...any) -> ...any,
    Destroy: (self: any, ...any) -> ...any,
    Open: (self: any, ...any) -> ...any,
    SetActions: (self: any, ...any) -> ...any,
    SetEnabled: (self: any, ...any) -> ...any,
    [string]: any, -- controller may have additional members
}

export type DataTableControl = {
    GetColumns: (self: any, ...any) -> ...any,
    GetItems: (self: any, ...any) -> ...any,
    GetSelected: (self: any, ...any) -> ...any,
    MoveColumn: (self: any, ...any) -> ...any,
    Select: (self: any, ...any) -> ...any,
    SetCell: (self: any, ...any) -> ...any,
    SetColumnPinned: (self: any, ...any) -> ...any,
    SetColumnWidth: (self: any, ...any) -> ...any,
    SetItems: (self: any, ...any) -> ...any,
    Sort: (self: any, ...any) -> ...any,
    [string]: any, -- controller may have additional members
}

export type DrawList = {
    Begin: (self: any, ...any) -> ...any,
    Circle: (self: any, ...any) -> ...any,
    CircleFilled: (self: any, ...any) -> ...any,
    Clear: (self: any, ...any) -> ...any,
    Destroy: (self: any, ...any) -> ...any,
    End: (self: any, ...any) -> ...any,
    GetCanvas: (self: any, ...any) -> ...any,
    GetCount: (self: any, ...any) -> ...any,
    HitTest: (self: any, ...any) -> ...any,
    Icon: (self: any, ...any) -> ...any,
    Image: (self: any, ...any) -> ...any,
    Interact: (self: any, ...any) -> ...any,
    Line: (self: any, ...any) -> ...any,
    Polyline: (self: any, ...any) -> ...any,
    Rect: (self: any, ...any) -> ...any,
    RectFilled: (self: any, ...any) -> ...any,
    SetClip: (self: any, ...any) -> ...any,
    SetVisible: (self: any, ...any) -> ...any,
    Text: (self: any, ...any) -> ...any,
    Triangle: (self: any, ...any) -> ...any,
    TriangleFilled: (self: any, ...any) -> ...any,
}

export type DrawShape = {
    Destroy: (self: any, ...any) -> ...any,
    GetRoot: (self: any, ...any) -> ...any,
    HitTest: (self: any, ...any) -> ...any,
    Set: (self: any, ...any) -> ...any,
    SetVisible: (self: any, ...any) -> ...any,
}

export type DropdownControl = {
    Button: TextButton,
    Label: TextLabel,
    Row: GuiObject,
    Close: (self: any) -> DropdownControl,
    Get: (self: any) -> any,
    IsOpen: (self: any) -> boolean,
    Open: (self: any) -> DropdownControl,
    Set: (self: any, value: any, silent: boolean?) -> DropdownControl,
    SetEnabled: (self: any, value: boolean) -> DropdownControl,
    SetOptions: (self: any, values: AnyTable, silent: boolean?) -> DropdownControl,
    [string]: any, -- controller may have additional members
}

export type ExtensionContext = {
    Animate: (self: any, ...any) -> ...any,
    Connect: (self: any, ...any) -> ...any,
    CreateDock: (self: any, ...any) -> ...any,
    CreateDrawList: (self: any, ...any) -> ...any,
    CreateLayout: (self: any, ...any) -> ...any,
    CreateTab: (self: any, ...any) -> ...any,
    CreateWindow: (self: any, ...any) -> ...any,
    Emit: (self: any, ...any) -> ...any,
    GetId: (self: any, ...any) -> ...any,
    GetUI: (self: any, ...any) -> ...any,
    Interact: (self: any, ...any) -> ...any,
    MountComponent: (self: any, ...any) -> ...any,
    On: (self: any, ...any) -> ...any,
    OnCleanup: (self: any, ...any) -> ...any,
    Once: (self: any, ...any) -> ...any,
    RegisterAppearance: (self: any, ...any) -> ...any,
    RegisterCommand: (self: any, ...any) -> ...any,
    RegisterComponent: (self: any, ...any) -> ...any,
    RegisterIconPack: (self: any, ...any) -> ...any,
    RegisterTheme: (self: any, ...any) -> ...any,
    Track: (self: any, ...any) -> ...any,
}

export type FloatingGroup = {
    Add: (self: any, ...any) -> ...any,
    Destroy: (self: any, ...any) -> ...any,
    MoveBy: (self: any, ...any) -> ...any,
    Remove: (self: any, ...any) -> ...any,
    SetAlwaysOnTop: (self: any, ...any) -> ...any,
}

export type Form = {
    Destroy: (self: any, ...any) -> ...any,
    Get: (self: any, ...any) -> ...any,
    GetControl: (self: any, ...any) -> ...any,
    GetValues: (self: any, ...any) -> ...any,
    Reset: (self: any, ...any) -> ...any,
    Set: (self: any, ...any) -> ...any,
    Submit: (self: any, ...any) -> ...any,
    Validate: (self: any, ...any) -> ...any,
}

export type Glyph = {
    Render: (self: any, ...any) -> ...any,
    Set: (self: any, ...any) -> ...any,
}

export type Interaction = {
    Destroy: (self: any, ...any) -> ...any,
    SetEnabled: (self: any, ...any) -> ...any,
}

export type KeybindControl = {
    Get: (self: any) -> EnumItem,
    Refresh: (self: any) -> any,
    Set: (self: any, key: EnumItem) -> KeybindControl,
    [string]: any, -- controller may have additional members
}

export type Layout = {
    Add: (self: any, ...any) -> ...any,
    ConfigureItem: (self: any, ...any) -> ...any,
    Destroy: (self: any, ...any) -> ...any,
    GetContentSize: (self: any, ...any) -> ...any,
    Remove: (self: any, ...any) -> ...any,
    SetOptions: (self: any, ...any) -> ...any,
    Update: (self: any, ...any) -> ...any,
}

export type ListBoxControl = {
    Get: (self: any) -> any,
    Set: (self: any, value: any, silent: boolean?) -> ListBoxControl,
    SetItems: (self: any, values: AnyTable, silent: boolean?) -> ListBoxControl,
    [string]: any, -- controller may have additional members
}

export type Manager = {
    ApplyWorkspace: (self: any, data: AnyTable) -> (boolean, any),
    Cascade: (self: any) -> any,
    CloseWindow: (self: any, id: string) -> boolean,
    CreateDock: (self: any, ...any) -> ...any,
    CreateWindow: (self: any, id: string, options: WindowOptions?, builder: Callback?) -> UI,
    Destroy: (self: any) -> any,
    ExportWorkspace: (self: any, ...any) -> ...any,
    Focus: (self: any, id: string) -> boolean,
    GetWindow: (self: any, id: string) -> UI?,
    GetWorkspace: (self: any) -> AnyTable,
    ImportWorkspace: (self: any, ...any) -> ...any,
    RegisterDockFactory: (self: any, ...any) -> ...any,
    SetAppearance: (self: any, ...any) -> ...any,
    SetDensity: (self: any, ...any) -> ...any,
    SetTheme: (self: any, ...any) -> ...any,
    Tile: (self: any) -> boolean,
    TransferDock: (self: any, ...any) -> ...any,
}

export type Module = {
    VERSION: string,
    ContrastRatio: (a: Color3, b: Color3) -> number,
    CreateSignal: () -> Signal,
    DecodeConfig: (json: string) -> (any, string?),
    DecodeLayout: (json: string) -> (AnyTable?, string?),
    EncodeConfig: (value: any) -> (string?, string?),
    EncodeLayout: (data: AnyTable) -> (string?, string?),
    GetEnvironmentCapabilities: () -> AnyTable,
    IsIdentifier: (value: any) -> boolean,
    PlayIntro: (options: AnyTable?) -> (boolean, string?),
    RegisterComponent: (self: any, name: string, builder: Callback) -> any,
    ValidateLayout: (data: AnyTable) -> (AnyTable?, string?),
    new: (options: WindowOptions?) -> UI,
    newManager: (options: ManagerOptions?) -> Manager,
}

export type MultiSelectControl = {
    Clear: (self: any, silent: boolean?) -> MultiSelectControl,
    Close: (self: any) -> MultiSelectControl,
    Get: (self: any) -> AnyTable,
    IsOpen: (self: any) -> boolean,
    Open: (self: any) -> MultiSelectControl,
    SelectAll: (self: any, silent: boolean?) -> MultiSelectControl,
    Set: (self: any, values: AnyTable, silent: boolean?) -> MultiSelectControl,
    SetEnabled: (self: any, value: boolean) -> MultiSelectControl,
    SetOptions: (self: any, values: AnyTable, silent: boolean?) -> MultiSelectControl,
    [string]: any, -- controller may have additional members
}

export type NodeCanvas = {
    AddNode: (self: any, ...any) -> ...any,
    ConnectNodes: (self: any, ...any) -> ...any,
    Destroy: (self: any, ...any) -> ...any,
    DisconnectNodes: (self: any, ...any) -> ...any,
    GetEdges: (self: any, ...any) -> ...any,
    GetNode: (self: any, ...any) -> ...any,
    GetNodes: (self: any, ...any) -> ...any,
    GetSelected: (self: any, ...any) -> ...any,
    GetView: (self: any, ...any) -> ...any,
    HitTest: (self: any, ...any) -> ...any,
    MoveNode: (self: any, ...any) -> ...any,
    Refresh: (self: any, ...any) -> ...any,
    RemoveNode: (self: any, ...any) -> ...any,
    ScreenToWorld: (self: any, ...any) -> ...any,
    Select: (self: any, ...any) -> ...any,
    SetView: (self: any, ...any) -> ...any,
    WorldToScreen: (self: any, ...any) -> ...any,
    ZoomAt: (self: any, ...any) -> ...any,
}

export type Notification = {
    closed: boolean,
    Frame: GuiObject,
    Title: string,
    Message: string,
    Duration: number,
    remaining: number,
    Dismiss: (self: any, immediate: boolean?) -> any,
    SetPaused: (self: any, value: boolean) -> Notification,
    Update: (self: any, text: string, newDuration: number?) -> boolean,
    [string]: any, -- controller may have additional members
}

export type NumberControl = {
    Row: GuiObject,
    Label: TextLabel,
    ValueLabel: TextLabel,
    Get: (self: any) -> number,
    Set: (self: any, value: number, silent: boolean?) -> NumberControl,
    [string]: any, -- controller may have additional members
}

export type NumberEditor = {
    Get: (self: any) -> number,
    Set: (self: any, value: number, silent: boolean?) -> NumberEditor,
    SetEnabled: (self: any, value: boolean) -> NumberEditor,
    [string]: any, -- controller may have additional members
}

export type Panel = {
    id: string,
    title: string,
    ui: UI,
    tab: Tab,
    frame: GuiObject,
    ActionToolbar: (self: any, actions: MenuEntries, options: AnyTable?) -> ToolbarController,
    AppearanceControls: (self: any, ...any) -> ...any,
    Badge: (self: any, text: string, kind: string?) -> TextLabel,
    BindContextMenu: (self: any, ...any) -> ...any,
    Button: (self: any, text: string, callback: (() -> ())?, style: ButtonStyleOrString?, icon: string?) -> (TextButton, WidgetStyle?),
    ButtonGroup: (self: any, actions: AnyTable, options: AnyTable?) -> {TextButton},
    Chart: (self: any, title: string, options: AnyTable?) -> Chart,
    Checkbox: (self: any, text: string, default: any, callback: Callback?, config: AnyTable?) -> CheckboxControl,
    ColorPicker: (self: any, text: string, default: Color3, callback: ((Color3, number) -> ())?, options: AnyTable?) -> ColorControl,
    ComboBox: (self: any, text: string, options: AnyTable, default: string?, callback: ((string) -> ())?, config: AnyTable?) -> ComboBoxControl,
    Component: (self: any, name: string, props: AnyTable?, options: AnyTable?) -> Component,
    ContextMenu: (self: any, ...any) -> ...any,
    CreateLayout: (self: any, ...any) -> ...any,
    DataTable: (self: any, columns: AnyTable, rows: AnyTable, options: AnyTable?) -> DataTableControl,
    Destroy: (self: any) -> any,
    Detach: (self: any, x: number?, y: number?, w: number?, h: number?) -> Panel,
    Dock: (self: any, side: string?, order: number?) -> Panel,
    DockOutside: (self: any, edge: string, along: number?) -> Panel,
    DockScreen: (self: any, edge: string, along: number?) -> Panel,
    DragNumber: (self: any, text: string, min: number, max: number, default: number, callback: ((number) -> ())?, step: number?) -> NumberEditor,
    Dropdown: (self: any, text: string, options: AnyTable, default: any, callback: Callback?) -> DropdownControl,
    Fill: (self: any, ...any) -> ...any,
    Float: (self: any, x: number?, y: number?, w: number?, h: number?) -> Panel,
    Focus: (self: any, ...any) -> ...any,
    Form: (self: any, schema: AnyTable, options: AnyTable?) -> Form,
    Game: (self: any, ...any) -> ...any,
    GetChrome: (self: any, ...any) -> ...any,
    GetContentContainer: (self: any) -> GuiObject,
    GetDrawList: (self: any, ...any) -> ...any,
    GetFrame: (self: any) -> GuiObject,
    GetHeaderContainer: (self: any) -> GuiObject,
    GetPlacement: (self: any, ...any) -> ...any,
    GetWindowRect: (self: any, ...any) -> ...any,
    Graph: (self: any, ...any) -> ...any,
    Hub: (self: any, ...any) -> ...any,
    IconButton: (self: any, icon: string, text: string, callback: (() -> ())?, style: ButtonStyleOrString?) -> (TextButton, WidgetStyle?),
    IdentityCard: (self: any, ...any) -> ...any,
    Image: (self: any, ...any) -> ...any,
    Input: (self: any, text: string, placeholder: string?, callback: ((string, boolean) -> ())?) -> TextBox,
    InputNumber: (self: any, text: string, min: number, max: number, default: number, callback: ((number) -> ())?, step: number?) -> NumberEditor,
    IsAlwaysOnTop: (self: any, ...any) -> ...any,
    IsDetached: (self: any, ...any) -> ...any,
    IsFullscreen: (self: any, ...any) -> ...any,
    Keybind: (self: any, text: string, default: EnumItem?, callback: (() -> ())?) -> KeybindControl,
    Label: (self: any, text: string) -> TextLabel,
    ListBox: (self: any, text: string, items: AnyTable, default: any, callback: Callback?, options: AnyTable?) -> ListBoxControl,
    LiveStat: (self: any, name: string, get: Callback, interval: number?) -> (TextLabel, UpdateJob),
    MenuBar: (self: any, menus: MenuEntries) -> ToolbarController,
    MenuButton: (self: any, text: string, actions: MenuEntries, icon: string?) -> any,
    MotionControls: (self: any, ...any) -> ...any,
    MountNative: (self: any, properties: AnyTable?) -> GuiObject,
    MoveToTab: (self: any, ...any) -> ...any,
    MultiSelect: (self: any, text: string, options: AnyTable, defaults: AnyTable?, callback: (({any}) -> ())?) -> MultiSelectControl,
    NodeCanvas: (self: any, options: AnyTable?) -> NodeCanvas,
    PlayerList: (self: any, ...any) -> ...any,
    Profile: (self: any, ...any) -> ...any,
    PropertyGrid: (self: any, properties: AnyTable, callback: Callback?, options: AnyTable?) -> PropertyControl,
    Question: (self: any, ...any) -> ...any,
    RadioGroup: (self: any, text: string, options: AnyTable, default: any, callback: Callback?) -> ChoiceControl,
    RangeSlider: (self: any, text: string, min: number, max: number, default: AnyTable?, callback: ((number, number) -> ())?, step: number?) -> RangeControl,
    ReturnToWindow: (self: any, side: string?) -> Panel,
    SearchBox: (self: any, ...any) -> ...any,
    SegmentedControl: (self: any, text: string, options: AnyTable, default: any, callback: Callback?) -> ChoiceControl,
    Separator: (self: any) -> any,
    SetAlwaysOnTop: (self: any, ...any) -> ...any,
    SetAutoHide: (self: any, ...any) -> ...any,
    SetChrome: (self: any, options: AnyTable) -> Panel,
    SetCollapsed: (self: any, ...any) -> ...any,
    SetContextMenu: (self: any, actions: MenuProvider, options: AnyTable?) -> ContextMenuHandle,
    SetDragHandle: (self: any, handle: GuiObject?) -> any,
    SetIcon: (self: any, ...any) -> ...any,
    SetTitle: (self: any, title: string) -> boolean,
    SetWindowPosition: (self: any, ...any) -> ...any,
    SetWindowSize: (self: any, ...any) -> ...any,
    ShowDockMenu: (self: any, ...any) -> ...any,
    Slider: (self: any, text: string, min: number, max: number, default: number, callback: ((number) -> ())?, step: number?) -> NumberControl,
    Split: (self: any, target: Panel, side: string?, ratio: number?) -> Panel,
    StackWith: (self: any, target: Panel) -> Panel,
    Stat: (self: any, name: string, get: Callback) -> TextLabel,
    StateLabel: (self: any, ...any) -> ...any,
    StyleWidget: (self: any, ...any) -> ...any,
    Toggle: (self: any, text: string, default: boolean?, callback: ((boolean) -> ())?) -> BooleanControl,
    ToggleFullscreen: (self: any, ...any) -> ...any,
    Toolbar: (self: any, actions: MenuEntries, options: AnyTable?) -> (Frame, ToolbarController),
    TreeView: (self: any, nodes: AnyTable, callback: Callback?, options: AnyTable?) -> TreeControl,
    UseStandardContent: (self: any) -> Panel,
    VirtualList: (self: any, items: AnyTable, options: AnyTable?) -> VirtualListControl,
}

export type Popup = {
    Activate: (self: any, ...any) -> ...any,
    Back: (self: any, ...any) -> ...any,
    Close: (self: any, ...any) -> ...any,
    Move: (self: any, ...any) -> ...any,
    Refresh: (self: any, ...any) -> ...any,
    SetEntries: (self: any, ...any) -> ...any,
}

export type PropertyControl = {
    Get: (self: any, id: string) -> any,
    GetValues: (self: any) -> AnyTable,
    Set: (self: any, id: string, value: any, silent: boolean?) -> any,
    SetValues: (self: any, values: AnyTable, silent: boolean?) -> PropertyControl,
    [string]: any, -- controller may have additional members
}

export type RangeControl = {
    Get: (self: any) -> (number, number),
    Set: (self: any, low: number, high: number, silent: boolean?) -> RangeControl,
    SetEnabled: (self: any, value: boolean) -> RangeControl,
    [string]: any, -- controller may have additional members
}

export type ResponsiveLayout = {
    Destroy: (self: any, ...any) -> ...any,
    Refresh: (self: any, ...any) -> ...any,
}

export type Scope = {
    Add: (self: any, ...any) -> ...any,
    Animate: (self: any, ...any) -> ...any,
    Connect: (self: any, ...any) -> ...any,
    Destroy: (self: any, ...any) -> ...any,
    Interact: (self: any, ...any) -> ...any,
    On: (self: any, ...any) -> ...any,
    Once: (self: any, ...any) -> ...any,
    Track: (self: any, ...any) -> ...any,
}

export type Signal = {
    Connect: (self: any, ...any) -> ...any,
    Destroy: (self: any, ...any) -> ...any,
    Fire: (self: any, ...any) -> ...any,
    Once: (self: any, ...any) -> ...any,
}

export type StateStore = {
    Bind: (self: any, ...any) -> ...any,
    Destroy: (self: any, ...any) -> ...any,
    Get: (self: any, ...any) -> ...any,
    Patch: (self: any, ...any) -> ...any,
    Set: (self: any, ...any) -> ...any,
    Snapshot: (self: any, ...any) -> ...any,
    Subscribe: (self: any, ...any) -> ...any,
    Transaction: (self: any, ...any) -> ...any,
}

export type Tab = {
    name: string,
    ui: UI,
    Destroy: (self: any) -> boolean,
    Dock: (self: any, title: string, options: DockOptions?) -> Panel,
    GetPanel: (self: any, id: string) -> Panel?,
    RequestLayout: (self: any, ...any) -> ...any,
    Section: (self: any, title: string, options: DockOptions?) -> Panel,
    SetIcon: (self: any, name: string) -> Tab,
    SetPinned: (self: any, value: boolean) -> Tab,
    SubTab: (self: any, name: string, options: TabOptionsOrBoolean?, icon: string?) -> Tab,
}

export type TabGroup = {
    Destroy: (self: any, ...any) -> ...any,
    GetSubTab: (self: any, name: string) -> Tab?,
    GetSubTabs: (self: any, ...any) -> ...any,
    IsExpanded: (self: any, ...any) -> ...any,
    Open: (self: any, ...any) -> ...any,
    Select: (self: any, name: TabOrString) -> boolean,
    SetExpanded: (self: any, value: boolean) -> TabGroup,
    SetIcon: (self: any, ...any) -> ...any,
    SetPinned: (self: any, ...any) -> ...any,
    SubTab: (self: any, name: string, options: TabOptionsOrBoolean?, icon: string?) -> Tab,
}

export type ToolbarController = {
    GetChecked: (self: any, id: any) -> any,
    SetActions: (self: any, actions: AnyTable) -> ToolbarController,
    SetChecked: (self: any, id: any, value: boolean, silent: boolean?) -> boolean,
    SetEnabled: (self: any, id: any, enabled: boolean) -> boolean,
    [string]: any, -- controller may have additional members
}

export type TreeControl = {
    ExpandAll: (self: any, ...any) -> ...any,
    Filter: (self: any, ...any) -> ...any,
    GetSelected: (self: any, ...any) -> ...any,
    IsExpanded: (self: any, ...any) -> ...any,
    MoveNode: (self: any, ...any) -> ...any,
    Select: (self: any, ...any) -> ...any,
    SetExpanded: (self: any, ...any) -> ...any,
    SetNodes: (self: any, ...any) -> ...any,
    [string]: any, -- controller may have additional members
}

export type UI = {
    fps: number,
    home: Tab,
    current: Tab?,
    title: string,
    name: string,
    gui: ScreenGui,
    root: GuiObject,
    main: GuiObject,
    Animate: (self: any, ...any) -> ...any,
    AnimateShape: (self: any, ...any) -> ...any,
    AnimateValue: (self: any, ...any) -> ...any,
    ApplyLayout: (self: any, data: AnyTable) -> (boolean, string?),
    AuditVisuals: (self: any, options: AnyTable?) -> AnyTable,
    BatchLayout: (self: any, ...any) -> ...any,
    BindConfig: (self: any, key: string, control: any, kind: string?) -> any,
    BindContextMenu: (self: any, target: GuiObject, actions: MenuProvider, options: AnyTable?) -> ContextMenuHandle,
    BindIcon: (self: any, ...any) -> ...any,
    BindInteraction: (self: any, ...any) -> ...any,
    CancelSmoothScroll: (self: any, ...any) -> ...any,
    Center: (self: any) -> any,
    CheckVersion: (self: any, latest: VersionProvider, notify: boolean?) -> (boolean, string),
    CheckVersionInfo: (self: any, latest: VersionProvider, notify: boolean?) -> (boolean, any),
    CheckpointLayout: (self: any, ...any) -> ...any,
    ClearNotifications: (self: any) -> number,
    Close: (self: any) -> boolean,
    CloseCommandPalette: (self: any, ...any) -> ...any,
    ClosePopup: (self: any, reason: string?) -> any,
    CollectClientMetrics: (self: any, ...any) -> ...any,
    ContextMenu: (self: any, target: GuiObject, actions: MenuProvider, options: AnyTable?) -> (Callback, ContextMenuHandle),
    ContrastRatio: (a: Color3, b: Color3) -> number,
    CopyConfig: (self: any) -> (boolean, string?),
    CopyToClipboard: (self: any, text: string) -> (boolean, string?),
    CreateAppearanceTab: (self: any, ...any) -> ...any,
    CreateChart: (self: any, ...any) -> ...any,
    CreateColorEditor: (self: any, ...any) -> ...any,
    CreateDrawList: (self: any, parent: GuiObject, options: AnyTable?) -> DrawList,
    CreateFloatingGroup: (self: any, ...any) -> ...any,
    CreateGlyph: (self: any, ...any) -> ...any,
    CreateLayout: (self: any, ...any) -> ...any,
    CreateNative: (self: any, class: string, parent: Instance, properties: AnyTable?, styleRole: string?) -> Instance,
    CreateScope: (self: any, ...any) -> ...any,
    CreateSignal: () -> Signal,
    CreateState: (self: any, initial: AnyTable?, name: string?) -> StateStore,
    CreateWindow: (self: any, options: CustomWindowOptions) -> Panel,
    DecodeConfig: (json: string) -> (any, string?),
    DecodeLayout: (json: string) -> (AnyTable?, string?),
    DeleteLayoutPreset: (self: any, ...any) -> ...any,
    Destroy: (self: any, ...any) -> ...any,
    DisableExtension: (self: any, ...any) -> ...any,
    Dock: (self: any, title: string, options: DockOptions?) -> Panel,
    Emit: (self: any, ...any) -> ...any,
    EnableExtension: (self: any, ...any) -> ...any,
    EnableHistory: (self: any, ...any) -> ...any,
    EnablePersistence: (self: any, options: PersistenceOptions?) -> (UIOrFalse, string?),
    EnableSmoothScrollFor: (self: any, ...any) -> ...any,
    EncodeConfig: (value: any) -> (string?, string?),
    EncodeLayout: (data: AnyTable) -> (string?, string?),
    ExcludeConfig: (self: any, control: any) -> any,
    ExportConfig: (self: any) -> (string?, string?),
    ExportLayout: (self: any) -> (string?, string?),
    FindDockTabTarget: (self: any, ...any) -> ...any,
    FindDockWindowTarget: (self: any, ...any) -> ...any,
    FinishMotion: (self: any, kind: string?) -> UI,
    Focus: (self: any, ...any) -> ...any,
    GetAppearance: (self: any) -> AnyTable,
    GetAppearances: (self: any, ...any) -> ...any,
    GetButtonWidthMode: (self: any) -> string,
    GetCapabilities: (self: any) -> AnyTable,
    GetChartTypes: (self: any, ...any) -> ...any,
    GetComponents: (self: any, ...any) -> ...any,
    GetConfig: (self: any, key: string, default: any) -> any,
    GetContentContainer: (self: any, ...any) -> ...any,
    GetDesignTokens: (self: any, ...any) -> ...any,
    GetDetachedDocks: (self: any, ...any) -> ...any,
    GetDiagnostics: (self: any, ...any) -> ...any,
    GetEnvironmentCapabilities: () -> AnyTable,
    GetExtensions: (self: any, ...any) -> ...any,
    GetFrameworkInfo: (self: any, ...any) -> ...any,
    GetIconPacks: (self: any, ...any) -> ...any,
    GetLayout: (self: any) -> AnyTable,
    GetLayoutPreset: (self: any, ...any) -> ...any,
    GetLayoutPresets: (self: any, ...any) -> ...any,
    GetMotionEasings: (self: any, ...any) -> ...any,
    GetMotionEffects: (self: any, ...any) -> ...any,
    GetMotionOptions: (self: any) -> AnyTable,
    GetMotionProfile: (self: any, ...any) -> ...any,
    GetMotionProfiles: (self: any, ...any) -> ...any,
    GetNotifications: (self: any) -> {Notification},
    GetPanel: (self: any, id: string, tabName: string?) -> Panel?,
    GetRootContainer: (self: any, ...any) -> ...any,
    GetRuntimeStatus: (self: any, ...any) -> ...any,
    GetSmoothScrollOptions: (self: any, ...any) -> ...any,
    GetState: (self: any, name: string) -> StateStore?,
    GetStorageStatus: (self: any) -> StorageStatus,
    GetTab: (self: any, name: string) -> Tab?,
    GetTabGroup: (self: any, name: string) -> TabGroup?,
    GetThemeContrast: (self: any, ...any) -> ...any,
    GetThemes: (self: any) -> {string},
    GetTooltipOptions: (self: any, ...any) -> ...any,
    GetVersion: (self: any) -> string,
    GetWidgetStyle: (self: any, ...any) -> ...any,
    GetWindowContainer: (self: any, ...any) -> ...any,
    GetWindowRect: (self: any) -> WindowRect,
    HideTooltip: (self: any, ...any) -> ...any,
    ImportConfig: (self: any, json: string, options: LoadOptions?) -> (boolean, any),
    ImportLayout: (self: any, json: string) -> (boolean, string?),
    IsExtensionEnabled: (self: any, ...any) -> ...any,
    IsIdentifier: (value: any) -> boolean,
    IsMaximized: (self: any) -> boolean,
    IsVisualPriority: (self: any, ...any) -> ...any,
    ListProfiles: (self: any) -> {string},
    Load: (self: any, profile: string?, options: LoadOptions?) -> (boolean, any),
    LoadExtension: (self: any, ...any) -> ...any,
    LoadLayoutPreset: (self: any, ...any) -> ...any,
    Maximize: (self: any) -> boolean,
    MenuBar: (self: any, menus: MenuEntries) -> ToolbarController,
    Minimize: (self: any) -> boolean,
    Modal: (self: any, title: string, message: string, actions: AnyTable?) -> Callback,
    MountComponent: (self: any, ...any) -> ...any,
    Notify: (self: any, message: NotificationMessage, seconds: number?, extra: NotificationOptions?) -> Notification?,
    On: (self: any, ...any) -> ...any,
    OnAppearanceChanged: (self: any, ...any) -> ...any,
    OnUnload: (self: any, callback: Callback) -> any,
    Once: (self: any, ...any) -> ...any,
    OpenCommandPalette: (self: any, ...any) -> ...any,
    OpenContextMenu: (self: any, ...any) -> ...any,
    OpenPerformanceWindow: (self: any) -> any,
    OpenPlayerBrowser: (self: any, options: AnyTable?) -> any,
    OpenPopup: (self: any, anchor: GuiObject, entries: MenuEntries, options: AnyTable?) -> Popup,
    PatchAppearance: (self: any, ...any) -> ...any,
    PlayEntrance: (self: any, ...any) -> ...any,
    PlayIntro: (options: AnyTable?) -> (boolean, string?),
    RedoLayout: (self: any, ...any) -> ...any,
    RefreshVisualPriority: (self: any, ...any) -> ...any,
    RegisterAppearance: (self: any, ...any) -> ...any,
    RegisterChartType: (self: any, ...any) -> ...any,
    RegisterCommand: (self: any, id: string, title: string, callback: Callback, keywords: string?) -> any,
    RegisterComponent: (self: any, name: string, builder: Callback) -> any,
    RegisterExtension: (self: any, ...any) -> ...any,
    RegisterIconPack: (self: any, ...any) -> ...any,
    RegisterTheme: (self: any, ...any) -> ...any,
    RemoveCommand: (self: any, ...any) -> ...any,
    ResetHistory: (self: any, ...any) -> ...any,
    ResolveIcon: (self: any, ...any) -> ...any,
    RestoreWindow: (self: any) -> boolean,
    RunCommand: (self: any, ...any) -> ...any,
    Save: (self: any, profile: string?) -> (boolean, string),
    SaveLayoutPreset: (self: any, ...any) -> ...any,
    ScheduleUpdate: (self: any, interval: number, callback: Callback, options: AnyTable?) -> UpdateJob,
    ScrollBy: (self: any, ...any) -> ...any,
    ScrollTo: (self: any, ...any) -> ...any,
    Section: (self: any, title: string, options: DockOptions?) -> Panel,
    SelectTab: (self: any, tab: TabOrString) -> boolean,
    SetAccentColor: (self: any, color: Color3) -> boolean,
    SetAnimations: (self: any, enabled: boolean) -> any,
    SetAppearance: (self: any, value: AppearanceOrString) -> (boolean, string?),
    SetAutoSave: (self: any, enabled: boolean) -> boolean,
    SetButtonWidthMode: (self: any, mode: string) -> (boolean, string?),
    SetConfig: (self: any, key: string, value: any) -> (boolean, string?),
    SetCornerRadius: (self: any, ...any) -> ...any,
    SetDensity: (self: any, ...any) -> ...any,
    SetDockSnapDistance: (self: any, ...any) -> ...any,
    SetExternalKeepVisible: (self: any, ...any) -> ...any,
    SetFontScale: (self: any, ...any) -> ...any,
    SetIconPack: (self: any, ...any) -> ...any,
    SetIconProvider: (self: any, ...any) -> ...any,
    SetIconSize: (self: any, n: number) -> any,
    SetIconsEnabled: (self: any, enabled: boolean) -> any,
    SetIdentity: (self: any, ...any) -> ...any,
    SetLocked: (self: any, value: boolean) -> any,
    SetMotionEffect: (self: any, kind: string, settings: AnyTable) -> any,
    SetMotionOptions: (self: any, patch: AnyTable) -> any,
    SetMotionProfile: (self: any, name: string) -> (boolean, string?),
    SetResponsiveLayout: (self: any, ...any) -> ...any,
    SetSmoothScroll: (self: any, ...any) -> ...any,
    SetSmoothScrollOptions: (self: any, ...any) -> ...any,
    SetTextTooltip: (self: any, ...any) -> ...any,
    SetTextTooltips: (self: any, ...any) -> ...any,
    SetTheme: (self: any, name: string) -> boolean,
    SetTitle: (self: any, title: string) -> UI,
    SetTooltipOptions: (self: any, ...any) -> ...any,
    SetUpdateBudget: (self: any, maxJobs: number, maxMs: number) -> any,
    SetVisible: (self: any, value: boolean) -> any,
    SetVisualPriority: (self: any, enabled: boolean, order: number?) -> boolean,
    SetWindowContextMenu: (self: any, ...any) -> ...any,
    SetWindowPosition: (self: any, x: number, y: number) -> UI,
    SetWindowSize: (self: any, width: number, height: number) -> UI,
    StyleObject: (self: any, ...any) -> ...any,
    StyleWidget: (self: any, ...any) -> ...any,
    Supports: (self: any, feature: string) -> boolean,
    Tab: (self: any, name: string, options: TabOptionsOrBoolean?, icon: string?) -> Tab,
    TabGroup: (self: any, name: string, options: GroupOptions?) -> TabGroup,
    ToggleMaximized: (self: any) -> boolean,
    ToggleVisualPriority: (self: any, ...any) -> ...any,
    Tooltip: (self: any, target: GuiObject, text: string) -> any,
    UndoLayout: (self: any, ...any) -> ...any,
    Unload: (self: any) -> boolean,
    UnregisterComponent: (self: any, ...any) -> ...any,
    UnregisterExtension: (self: any, ...any) -> ...any,
    ValidateInvariants: (self: any) -> (boolean, AnyTable),
    ValidateLayout: (data: AnyTable) -> (AnyTable?, string?),
}

export type UpdateJob = {
    Destroy: (self: any, ...any) -> ...any,
    GetStats: (self: any, ...any) -> ...any,
    Pause: (self: any, ...any) -> ...any,
    Resume: (self: any, ...any) -> ...any,
    SetInterval: (self: any, ...any) -> ...any,
}

export type VirtualListControl = {
    GetItems: (self: any, ...any) -> ...any,
    Refresh: (self: any, ...any) -> ...any,
    SetItems: (self: any, ...any) -> ...any,
    [string]: any, -- controller may have additional members
}

export type WidgetStyle = {
    Destroy: (self: any, ...any) -> ...any,
    Refresh: (self: any, ...any) -> ...any,
    SetEnabled: (self: any, ...any) -> ...any,
    SetState: (self: any, ...any) -> ...any,
    SetStyle: (self: any, ...any) -> ...any,
}

return {}
