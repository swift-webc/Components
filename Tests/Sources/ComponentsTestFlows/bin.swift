import TestFlows

@main
enum ComponentsFlowTestMain {
    static func main() async {
        await TestFlowCLI.run(ComponentsFlowSuite.suite)
    }
}

enum ComponentsFlowSuite {
    static let suite = TestSuite("components", title: "Components flows", children: [
        .suite(MarkupComponentsFlowSuite.suite),
        .suite(WebComponentsFlowSuite.suite),
    ])
}
