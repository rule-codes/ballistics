import Ballistics
import Foundation
import Testing

private typealias Trajectory = Ballistics.Trajectory<Double>

extension `Ballistics.Trajectory Tests` {
    @Suite
    struct Laws {
        @Test
        func `Construction checks the velocity, then the acceleration, then the drag`() {
            #expect(throws: Trajectory.Error.velocity) { try Trajectory(velocity: .nan, acceleration: .nan, drag: -1) }
            #expect(throws: Trajectory.Error.velocity) { try Trajectory(velocity: .infinity, acceleration: 1, drag: .nan) }
            #expect(throws: Trajectory.Error.acceleration) { try Trajectory(velocity: 1, acceleration: .nan, drag: -1) }
            #expect(throws: Trajectory.Error.drag) { try Trajectory(velocity: 1, acceleration: 1, drag: .nan) }
        }

        @Test
        func `A flight in the plane is one trajectory per axis with the same drag`() throws {
            let (drag, pull) = (1.7, 9.81)
            let along = try Trajectory(velocity: -12, acceleration: pull, drag: drag)
            let across = try Trajectory(velocity: 30, acceleration: 0, drag: drag)
            var (x, y, vx, vy) = (0.0, 0.0, 30.0, -12.0)
            let step = 1e-4
            func rate(_ vx: Double, _ vy: Double) -> (Double, Double) { (-drag * vx, pull - drag * vy) }
            for index in 1...20_000 {
                let (ax1, ay1) = rate(vx, vy)
                let (ax2, ay2) = rate(vx + step / 2 * ax1, vy + step / 2 * ay1)
                let (ax3, ay3) = rate(vx + step / 2 * ax2, vy + step / 2 * ay2)
                let (ax4, ay4) = rate(vx + step * ax3, vy + step * ay3)
                x += step / 6 * (vx + 2 * (vx + step / 2 * ax1) + 2 * (vx + step / 2 * ax2) + (vx + step * ax3))
                y += step / 6 * (vy + 2 * (vy + step / 2 * ay1) + 2 * (vy + step / 2 * ay2) + (vy + step * ay3))
                vx += step / 6 * (ax1 + 2 * ax2 + 2 * ax3 + ax4)
                vy += step / 6 * (ay1 + 2 * ay2 + 2 * ay3 + ay4)
                if index.isMultiple(of: 5_000) {
                    let time = Double(index) * step
                    #expect(abs(x - across.position(at: time)) < 1e-6)
                    #expect(abs(y - along.position(at: time)) < 1e-6)
                    #expect(abs(vx - across.velocity(at: time)) < 1e-6)
                    #expect(abs(vy - along.velocity(at: time)) < 1e-6)
                }
            }
        }

        @Test
        func `The position is v t phi1(k t) plus a t squared phi2(k t)`() throws {
            let (velocity, acceleration) = (-40.0, 9.81)
            for drag in [0.5, 1.3, 4] {
                let throwing = try Trajectory(velocity: velocity, acceleration: acceleration, drag: drag)
                for time in [0.25, 1, 2.5] {
                    let z = drag * time
                    let first = (1 - exp(-z)) / z
                    let second = (z - 1 + exp(-z)) / (z * z)
                    let expected = velocity * time * first + acceleration * time * time * second
                    #expect(abs(throwing.position(at: time) - expected) <= 1e-12 * max(1, abs(expected)))
                    #expect(abs(throwing.velocity(at: time) - (velocity * exp(-z) + acceleration * time * first)) <= 1e-12 * 100)
                }
            }
        }

        @Test
        func `phi2 is summed as its series below one eighth and meets the direct form there`() throws {
            let throwing = try Trajectory(velocity: 0, acceleration: 2, drag: 1)
            let edge = 1.0 / 8
            let below = throwing.position(at: edge.nextDown) / (edge.nextDown * edge.nextDown)
            let above = throwing.position(at: edge) / (edge * edge)
            #expect(abs(below - above) < 1e-13)
            let tiny = 1e-7
            #expect(abs(throwing.position(at: tiny) / (tiny * tiny) - (1 - tiny / 3)) < 1e-12)
        }

        @Test
        func `Without drag the landing is the apex plus the root of twice the distance over the acceleration`() throws {
            let up = try Trajectory(velocity: -30, acceleration: 9.81, drag: 0)
            let top = up.position(at: up.apex)
            let landing = try #require(up.landing(at: 12))
            #expect(landing == up.apex + (2 * ((12 - top) / 9.81)).squareRoot())
        }

        @Test
        func `With drag the landing is the later end of a bracket with no scalar between its ends`() throws {
            for (velocity, acceleration, target) in [(-1500.0, 1200.0, 300.0), (1500, -1200, -300), (20, 9.81, 4)] {
                let throwing = try Trajectory(velocity: velocity, acceleration: acceleration, drag: 2.4)
                let landing = try #require(throwing.landing(at: target))
                let sign: Double = acceleration < 0 ? -1 : 1
                #expect(sign * throwing.position(at: landing) >= sign * target)
                #expect(sign * throwing.position(at: landing.nextDown) < sign * target)
            }
        }
    }
}
