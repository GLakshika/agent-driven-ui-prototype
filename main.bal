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

type CatalogItem record{
    string id;
    string description;
    string selectionHint;
};


CatalogItem[] componentCatalog = [
    {
        id: "HTTP",
        description: "Communicates with external APIs and web services.",
        selectionHint: "Use when retrieving, fetching or sending data to an external service."
    },
    {
        id: "TRANSFORM",
        description: "Transforms, maps, converts or reshapes data.",
        selectionHint: "Use when data must be modified, converted, mapped or restructured."
    },
    {
        id: "DATABASE",
        description: "Stores, retrieves or queries persistent data.",
        selectionHint: "Use when data must be saved, inserted, queried or retrieved from a database."
    }
];

listener http:Listener httpListener = new (8080);

service /api on httpListener {

    resource function post generate(GenerateRequest request) returns GenerateResponse|error {

    json selectionJson = check selectComponentsWithLLM(request.prompt);
    SelectionResponse selection = check selectionJson.cloneWithType();

    ComponentResponse[] components = [];
    boolean httpAdded = false;
    boolean transformAdded = false;
    boolean databaseAdded = false;

    foreach ComponentSelection item in selection.components {
        match item.'type.toUpperAscii() {
            "HTTP" => {
                if !httpAdded {
                    ComponentResponse component = getHttpComponent();
                    component.reason = item.reason;
                    components.push(component);
                    httpAdded = true;
                }
            }
            "TRANSFORM" => {
                if !transformAdded {
                    ComponentResponse component = getTransformComponent();
                    component.reason = item.reason;
                    components.push(component);
                    transformAdded = true;
                }
            }
            "DATABASE" => {
                if !databaseAdded {
                    ComponentResponse component = getDatabaseComponent();
                    component.reason = item.reason;
                    components.push(component);
                    databaseAdded = true;
                }
            }
            _ => {
                // Ignore unsupported component types.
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
