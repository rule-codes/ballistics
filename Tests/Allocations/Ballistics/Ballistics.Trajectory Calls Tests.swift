#if (os(macOS) || os(Linux)) && !DEBUG
    import Ballistics
    import Benchmark
    import Testing

    extension Allocations {
        @Test func `Ballistics.Trajectory, of Double, computes without allocating`() throws {
            let trajectory = try Ballistics.Trajectory<Double>(velocity: 20, acceleration: -9.81, drag: 0.1)
            Self.record("Ballistics.Trajectory.apex", expected: 0) { Benchmark.consume(trajectory.apex) }
            Self.record("Ballistics.Trajectory.landing(at:)", expected: 0) { Benchmark.consume(trajectory.landing(at: 0)) }
            Self.record("Ballistics.Trajectory.position(at:)", expected: 0) { Benchmark.consume(trajectory.position(at: 1.5)) }
            Self.record("Ballistics.Trajectory.velocity(at:)", expected: 0) { Benchmark.consume(trajectory.velocity(at: 1.5)) }
        }
    }
#endif
