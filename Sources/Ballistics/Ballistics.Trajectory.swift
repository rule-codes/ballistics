extension Ballistics {
    @frozen public struct Trajectory<Scalar: BinaryFloatingPoint> {
        public let velocity: Scalar

        public let acceleration: Scalar

        public let drag: Scalar

        public init(velocity: Scalar, acceleration: Scalar, drag: Scalar) throws(Error) {
            guard velocity.isFinite else { throw .velocity }
            guard acceleration.isFinite else { throw .acceleration }
            guard drag.isFinite, drag >= 0 else { throw .drag }
            self.velocity = velocity
            self.acceleration = acceleration
            self.drag = drag
        }
    }
}

extension Ballistics.Trajectory: Equatable {}
extension Ballistics.Trajectory: Hashable {}
extension Ballistics.Trajectory: Sendable where Scalar: Sendable {}

extension Ballistics.Trajectory where Scalar: Exponential.`Protocol` {
    public func position(at time: Scalar) -> Scalar {
        let z = drag * time
        return velocity * time * Self.first(z) + acceleration * time * time * Self.second(z)
    }

    public func velocity(at time: Scalar) -> Scalar {
        let z = drag * time
        return velocity * Scalar.exp(-z) + acceleration * time * Self.first(z)
    }

    private static func first(_ z: Scalar) -> Scalar {
        z == 0 ? 1 : -Scalar.expm1(-z) / z
    }

    private static func second(_ z: Scalar) -> Scalar {
        guard abs(z) < 1 / 8 else { return (z + Scalar.expm1(-z)) / (z * z) }
        var term: Scalar = 1 / 2
        var sum: Scalar = term
        for power in 3...14 {
            term *= -z / Scalar(power)
            sum += term
        }
        return sum
    }

    public var apex: Scalar {
        guard velocity * acceleration < 0 else { return 0 }
        guard drag > 0 else { return -velocity / acceleration }
        return Scalar.log1p(-drag * velocity / acceleration) / drag
    }

    public func landing(at position: Scalar) -> Scalar? {
        guard acceleration != 0 else { return nil }
        let early = apex
        let remaining = (position - self.position(at: early)) / acceleration
        guard remaining >= 0 else { return nil }
        guard remaining > 0 else { return early }
        guard drag > 0 else { return early + (2 * remaining).squareRoot() }
        let sign: Scalar = acceleration < 0 ? -1 : 1
        var (low, high) = (early, early + remaining * drag + 1 / drag)
        while true {
            let middle = low + (high - low) / 2
            guard middle > low, middle < high else { return high }
            if sign * self.position(at: middle) < sign * position { low = middle } else { high = middle }
        }
    }
}
