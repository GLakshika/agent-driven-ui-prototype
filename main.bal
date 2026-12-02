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
    string plan;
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
    string plan;
    ComponentSelection[] components;
};

type CatalogItem record{
    string id;
    string description;
    string selectionHint;
    UiSchema ui;
};


CatalogItem[] componentCatalog = [
    {
        id: "HTTP",
        description: "Communicates with external APIs and web services.",
        selectionHint: "Use when retrieving, fetching or sending data to an external service.",
        ui: {
            title: "HTTP Request Configuration",
            fields: [
                {name: "method", label: "HTTP Method", 'type: "select"},
                {name: "url", label: "Endpoint URL", 'type: "text"},
                {name: "headers", label: "Headers", 'type: "text"}
            ]
        }
    },
    {
        id: "TRANSFORM",
        description: "Transforms, maps, converts or reshapes data.",
        selectionHint: "Use when data must be modified, converted, mapped or restructured.",
        ui: {
            title: "Data Transformation",
            fields: [
                {name: "source", label: "Source Data", 'type: "text"},
                {name: "target", label: "Target Structure", 'type: "text"}
            ]
        }
    },
    {
        id: "DATABASE",
        description: "Stores, retrieves or queries persistent data.",
        selectionHint: "Use when data must be saved, inserted, queried or retrieved from a database.",
        ui: {
            title: "Data Configuration",
            fields: [
                {name: "host", label: "Database Host", 'type: "text"},
                {name: "port", label: "Port", 'type: "number"},
                {name: "database", label: "Database Name", 'type: "text"},
                {name: "username", label: "Username", 'type: "text"}
            ]
        }
    },
    {
        id: "FILE",
        description: "Reads data from files or writes data to files.",
        selectionHint: "Use when the workflow requires reading, loading or writing file data.",
        ui: {
            title: "File Configuration",
            fields: [
                {name: "path", label: "File Path", 'type: "text"},
                {name: "format", label: "File Format", 'type: "select"},
                {name: "operation", label: "File Operation", 'type: "select"}
            ]
        }
    }
];

listener http:Listener httpListener = new (8080);

service /api on httpListener {

    resource function post generate(GenerateRequest request) returns GenerateResponse|error {

    json selectionJson = check selectComponentsWithLLM(request.prompt);
    SelectionResponse selection = check selectionJson.cloneWithType();
    check validateSelection(selection);
    ComponentResponse[] components = [];

    foreach ComponentSelection item in selection.components {
        string componentType = item.'type.toUpperAscii();

        if isCatalogComponent(componentType) {
            boolean alreadyAdded = false;

            foreach ComponentResponse existing in components {
                if existing.component == componentType {
                    alreadyAdded = true;
                }
            }

            if !alreadyAdded {
                ComponentResponse component = check buildComponent(componentType, item.reason);
                components.push(component);
            }
        }
    }

    string message = components.length() > 0
        ? "Components selected successfully by LLM"
        : "No matching component found";

    return {
        message,
        plan:selection.plan,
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
function buildComponent(string componentType, string reason) returns ComponentResponse|error {
    foreach CatalogItem item in componentCatalog {
        if item.id.toUpperAscii() == componentType.toUpperAscii() {
            return {
                id: "step-" + componentType.toLowerAscii(),
                component: item.id,
                reason: reason,
                ui: item.ui
            };
        }
    }

    return error("Unsupported component type: " + componentType);
}
function isCatalogComponent(string componentType) returns boolean {
    foreach CatalogItem item in componentCatalog {
        if item.id.toUpperAscii() == componentType.toUpperAscii() {
            return true;
        }
    }

    return false;
}

function validateSelection(SelectionResponse selection) returns error? {

    if selection.plan.trim().length() == 0 {
        return error("The agent returned an empty workflow plan.");
    }

    foreach ComponentSelection item in selection.components {

        string componentType = item.'type.trim().toUpperAscii();

        if componentType.length() == 0 {
            return error("The agent returned an empty component type.");
        }

        if item.reason.trim().length() == 0 {
            return error("Missing reason for component: " + componentType);
        }

        if !isCatalogComponent(componentType) {
            return error("Unsupported component selected by agent: " + componentType);
        }
    }

    return;
}