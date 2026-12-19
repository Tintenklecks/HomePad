import Foundation
import IOKit.ps

func power() -> [[String]] {
  guard let snapshot = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
    let list = IOPSCopyPowerSourcesList(snapshot)?.takeRetainedValue() as? [CFTypeRef]
  else { return [["Akku", "Unbekannt"]] }
  for item in list {
    guard
      let info = IOPSGetPowerSourceDescription(snapshot, item)?.takeUnretainedValue()
        as? [String: Any],
      info["Type"] as? String == "InternalBattery",
      let current = info["Current Capacity"] as? Int,
      let max = info["Max Capacity"] as? Int, max > 0
    else { continue }
    let charging = info["Is Charging"] as? Bool == true
    let full = info["Is Charged"] as? Bool == true
    let ac = info["Power Source State"] as? String == "AC Power"
    return [
      ["Ladestand", "\(current*100/max) %"], ["Stromquelle", ac ? "Netzteil" : "Akku"],
      ["Status", full ? "Voll" : (charging ? "Lädt" : "Lädt nicht")],
    ]
  }
  return [["Akku", "Keiner erkannt"]]
}
FileHandle.standardOutput.write(try JSONEncoder().encode(["rows": power()]))
