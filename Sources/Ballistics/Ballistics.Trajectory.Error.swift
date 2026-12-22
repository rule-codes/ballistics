extension Ballistics.Trajectory {
    @frozen public enum Error: Swift::Error, Equatable {
        case velocity

        case acceleration

        case drag
    }
}
