import TestFlows

@main
enum ComponentsFlowTestMain {
    static func main() async {
        await TestFlowCLI.run(ComponentsFlowSuite.suite)
    }
}

enum ComponentsFlowSuite {
    static var suite: TestSuite { TestSuite("components", title: "Components flows", tests: flows) }

    static let flows: [Test] =
        MarkupComponentsFlowSuite.flows
        + WebComponentsFlowSuite.flows
}
