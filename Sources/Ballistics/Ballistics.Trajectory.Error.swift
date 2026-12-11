extension Ballistics.Trajectory {
    @frozen public enum Error: Swift::Error, Equatable, Sendable {
        case velocity

        case acceleration

        case drag
    }
}
