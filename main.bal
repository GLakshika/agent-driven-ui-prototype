import ballerina/http;

type GenerateRequest record {
    string prompt;
};

type UiField record {
    string name;
    string label;
    string 'type;
};

type UiSchema record {
    string title;
    UiField[] fields;
};

type ComponentResponse record {
    string id;
    string component;
    string reason;
    UiSchema ui;
};

type WorkflowPlan record {
    string name;
    string[] steps;
};

type GenerateResponse record {
    string message;
    WorkflowPlan workflow;
    ComponentResponse[] components;
};

type AgentTestRequest record {
    string prompt;
};

type ComponentSelection record {
    string 'type;
    string reason;
};

type SelectionResponse record {
    ComponentSelection[] components;
};

listener http:Listener httpListener = new (8080);

service /api on httpListener {

    resource function post generate(GenerateRequest request) returns GenerateResponse|error {

    json selectionJson = check selectComponentsWithLLM(request.prompt);
    SelectionResponse selection = check selectionJson.cloneWithType();

    ComponentResponse[] components = [];

    foreach ComponentSelection item in selection.components {
        match item.'type.toUpperAscii() {
            "HTTP" => {
                ComponentResponse component = getHttpComponent();
                component.reason = item.reason;
                components.push(component);
            }
            "TRANSFORM" => {
                ComponentResponse component = getTransformComponent();
                component.reason = item.reason;
                components.push(component);
            }
            "DATABASE" => {
                ComponentResponse component = getDatabaseComponent();
                component.reason = item.reason;
                components.push(component);
            }
            _ => {
                // Ignore component types that are not in our catalog.
            }
        }
    }

    string message = components.length() > 0
        ? "Components selected successfully by LLM"
        : "No matching component found";

    return {
        message,
        workflow: {
            name: "Generated Integration Workflow",
            steps: components.map(function (ComponentResponse component) returns string {
                return component.component;
            })
        },
        components
    };
}
    resource function post agentTest(AgentTestRequest request) returns json|error {
        return selectComponentsWithLLM(request.prompt);
    }
}
