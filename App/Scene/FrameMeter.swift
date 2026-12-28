#if DEBUG
    import Foundation
    import GameCore
    import QuartzCore

    /// Frame times and memory for the performance test in UITests.
    struct FrameMeter {
        private var gaps = [Double](repeating: 0, count: 1200)
        private var work = [Double](repeating: 0, count: 1200)
        private var count = 0
        /// How long each event took on the main thread. They get their names at
        /// the end, because writing them down takes longer than most events.
        private var events: [(GameEvent, Double)] = []

        mutating func add(_ event: GameEvent, _ time: Double) {
            guard count < gaps.count else { return }
            events.append((event, time))
        }

        mutating func add(gap: Double, work: Double) {
            guard count < gaps.count else { return }
            gaps[count] = gap
            self.work[count] = work
            count += 1
        }

        /// "frames=… fps=… p95=… worst=… worstAt=… update95=… memory=…". Times are in ms,
        /// memory in MB, and `worstAt` is the number of the slowest frame.
        var report: String? {
            guard count == gaps.count else { return nil }
            let sorted = gaps.sorted()
            let average = gaps.reduce(0, +) / Double(count)
            let slow = work.sorted()[count * 95 / 100]
            let worst = gaps.firstIndex(of: sorted[count - 1]) ?? 0
            let totals = Dictionary(events.map { (String("\($0)".prefix { $0.isLetter }), $1) }, uniquingKeysWith: +)
            func ms(_ seconds: Double) -> String { String(format: "%.2f", seconds * 1000) }
            return "frames=\(count) fps=\(String(format: "%.1f", 1 / average)) p95=\(ms(sorted[count * 95 / 100])) "
                + "worst=\(ms(sorted[count - 1])) worstAt=\(worst) update50=\(ms(work.sorted()[count / 2])) update95=\(ms(slow)) memory=\(Self.memory)"
                + totals.sorted { $0.value > $1.value }.prefix(6).map { " \($0.key)=\(ms($0.value))" }.joined()
        }

        private static var memory: Int {
            var info = task_vm_info_data_t()
            var size = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<natural_t>.size)
            let result = withUnsafeMutablePointer(to: &info) {
                $0.withMemoryRebound(to: integer_t.self, capacity: Int(size)) {
                    task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &size)
                }
            }
            return result == KERN_SUCCESS ? Int(info.phys_footprint / 1_048_576) : -1
        }
    }
#endif
