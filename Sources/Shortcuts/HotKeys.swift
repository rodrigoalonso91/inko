import Carbon

struct Key: Codable, Equatable {
  var code: UInt32
  var mods: UInt32
  init(_ code: UInt32, _ mods: Int = 0) {
    self.code = code
    self.mods = UInt32(mods)
  }
}

final class HotKeys {
  private var refs = [UInt32: EventHotKeyRef]()
  private var handler: EventHandlerRef?
  var action: (UInt32, Bool) -> Void = { _, _ in }

  init() {
    var types = [kEventHotKeyPressed, kEventHotKeyReleased].map {
      EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32($0))
    }
    InstallEventHandler(
      GetApplicationEventTarget(),
      { _, event, data in
        guard let event, let data else { return OSStatus(eventNotHandledErr) }
        var key = EventHotKeyID()
        let status = GetEventParameter(
          event, UInt32(kEventParamDirectObject), UInt32(typeEventHotKeyID),
          nil, MemoryLayout.size(ofValue: key), nil, &key)
        guard status == noErr, key.signature == 0x494E_4B4F else {
          return OSStatus(eventNotHandledErr)
        }
        Unmanaged<HotKeys>.fromOpaque(data).takeUnretainedValue().action(
          key.id, GetEventKind(event) == kEventHotKeyPressed)
        return noErr
      }, 2, &types, Unmanaged.passUnretained(self).toOpaque(), &handler)
  }

  func register(_ id: UInt32, _ key: Key) -> Bool {
    var ref: EventHotKeyRef?
    guard handler != nil,
      RegisterEventHotKey(
        key.code, key.mods, EventHotKeyID(signature: 0x494E_4B4F, id: id),
        GetApplicationEventTarget(), UInt32(kEventHotKeyExclusive), &ref) == noErr
    else { return false }
    refs[id] = ref
    return true
  }

  func remove(_ id: UInt32) {
    if let ref = refs.removeValue(forKey: id) { UnregisterEventHotKey(ref) }
  }

  deinit {
    for ref in refs.values { UnregisterEventHotKey(ref) }
    if let handler { RemoveEventHandler(handler) }
  }
}
