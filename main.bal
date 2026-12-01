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

type LLMTestRequest record {
    string prompt;
};

listener http:Listener httpListener = new (8080);

service /api on httpListener {

    resource function post generate(GenerateRequest request) returns GenerateResponse {

        string prompt = request.prompt.toLowerAscii();

        ComponentResponse[] components = [];

        // HTTP component
        if prompt.includes("http") ||
        prompt.includes("api") ||
        prompt.includes("endpoint") ||
        prompt.includes("web service") ||
        prompt.includes("remote service") ||
        prompt.includes("fetch") ||
        prompt.includes("retrieve") ||
        prompt.includes("call") ||
        prompt.includes("request") {
            components.push(getHttpComponent());
        }

        // Transformation component
        if prompt.includes("transform") ||
        prompt.includes("convert") ||
        prompt.includes("mapping") ||
        prompt.includes("json") ||
        prompt.includes("reshape") ||
        prompt.includes("format") ||
        prompt.includes("modify data") ||
        prompt.includes("process data") {
            components.push(getTransformComponent());
        }

        // Database component
        if prompt.includes("database") ||
        prompt.includes("postgres") ||
        prompt.includes("sql") ||
        prompt.includes("mysql") ||
        prompt.includes("store data") ||
        prompt.includes("save data") ||
        prompt.includes("persist") ||
        prompt.includes("relational store") ||
        prompt.includes("insert") {
            components.push(getDatabaseComponent());
        }

        string message = components.length() > 0
            ? "Components selected successfully"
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
    resource function post llmTest(LLMTestRequest request) returns json|error {
        return callLLM(request.prompt);
    }
        
}