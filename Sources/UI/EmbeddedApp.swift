public protocol EmbeddedApp {
    associatedtype Body: Scene

    static var body: Body { get }
}

extension EmbeddedApp {
    public static func main() {
        SceneHost.run(body)
    }
}
