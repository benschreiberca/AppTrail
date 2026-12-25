import Foundation

@main struct PowerTests {
  static func main() {
    let now = Date()
    var r = Reading()
    precondition(!r.canHold(.server) && r.charge == nil && r.cycles == nil)
    r.charge = 100
    r.ac = true
    r.thermal = "Nominal"
    precondition(r.canHold(.server) && r.canHold(.headless))
    precondition(!r.canHold(.travel) && !r.canHold(.everyday))
    precondition(r.advice(.desk).contains("limit") || r.advice(.desk).contains("Charging"))
    r.thermal = "Serious"
    precondition(!r.canHold(.server))
    r.thermal = "Nominal"
    r.ac = false
    precondition(!r.canHold(.headless))
    r.ac = true
    r.condition = "Service Recommended"
    precondition(!r.canHold(.server))
    precondition(Reading.percent(50, 100) == 50 && Reading.percent(4000, 5000) == 80)
    precondition(Reading.percent(0, 0) == nil && Reading.percent(120, 100) == nil)
    var h = History()
    h.add(100, true, now.addingTimeInterval(-90000))
    h.add(80, false, now)
    h.add(79, false, now.addingTimeInterval(1))
    precondition(h.values.count == 1)
    h.add(82, true, now.addingTimeInterval(330))
    precondition(h.values.count == 2)
    print("PASS power profiles, AC loss, thermal protection, service, unit conversion and history")
  }
}
