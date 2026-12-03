import ballerina/http;

type GenerateRequest record {
    string prompt;
};

type UiField record {
    string name;
    string label;
    string 'type;
    string[] options?;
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
    string clarification;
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
    string clarification?;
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
        selectionHint: "Use when the workflow requires calling REST APIs, sending HTTP requests, or retrieving or sending data to external web services.",
        ui: {
            title: "HTTP Request Configuration",
            fields: [
                {name: "method", label: "HTTP Method", 'type: "select", options: ["GET", "POST", "PUT", "DELETE"]},
                {name: "url", label: "Endpoint URL", 'type: "text"},
                {name: "headers", label: "Headers", 'type: "text"}
            ]
        }
    },
    {
        id: "TRANSFORM",
        description: "Transforms, maps, converts or reshapes data.",
        selectionHint: "Use when the workflow requires modifying, filtering, mapping, converting, restructuring, or changing data from one format or structure to another.",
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
        selectionHint: "Use when the workflow requires interacting with a database, including inserting, updating, saving, querying, or retrieving records.",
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
        selectionHint: "Use when the workflow requires reading, loading, processing, or writing file-based data, including CSV, JSON, XML, or other file formats.",
        ui: {
            title: "File Configuration",
            fields: [
                {name: "path", label: "File Path", 'type: "text"},
                {name: "format", label: "File Format", 'type: "select", options: ["CSV", "JSON", "XML"]},
                {name: "operation", label: "File Operation", 'type: "select", options: ["Read", "Write"]}
            ]
        }
    }
];

listener http:Listener httpListener = new (8080);

service /api on httpListener {

    resource function post generate(GenerateRequest request) returns http:Response|error {

        if request.prompt.trim().length() == 0 {
            http:Response response = new;
            response.statusCode = 400;
            response.setJsonPayload({
                message: "Prompt cannot be empty."
            });
            return response;
        }

    json selectionJson = check selectComponentsWithLLM(request.prompt);
    SelectionResponse selection = check selectionJson.cloneWithType();
    check validateSelection(selection);
    ComponentResponse[] components = [];

    string clarification = selection.clarification ?:"";

    if clarification.trim().length() == 0 {

        map<int> componentCounts = {};

        foreach ComponentSelection item in selection.components {
            string componentType = item.'type.trim().toUpperAscii();

            if isCatalogComponent(componentType) {
                int count = (componentCounts[componentType] ?: 0) + 1;
                componentCounts[componentType] = count;

                ComponentResponse component = check buildComponent(
                    componentType,
                    item.reason,
                    count
                );

                components.push(component);
            }
        }
    }
    string message = "";

    if clarification.trim().length() > 0 {
        message = "Clarification required";
    } else if components.length() > 0 {
        message = "Components selected successfully by LLM";
    } else {
        message = "No matching component found";
    }

    http:Response response = new;
    response.statusCode = 200;

    json componentsJson = check components.cloneWithType();

    json responseBody = {
        message,
        plan: selection.plan,
        clarification,
        workflow: {
            name: "Generated Integration Workflow",
            steps: components.map(function (ComponentResponse component) returns string {
                return component.component;
            })
        },
        components: componentsJson
    };

        response.setJsonPayload(responseBody);

        return response;
    }
    resource function post agentTest(AgentTestRequest request) returns json|error {
        return selectComponentsWithLLM(request.prompt);
    }
    
}
function buildComponent(
    string componentType,
    string reason,
    int instanceNumber
) returns ComponentResponse|error {

    foreach CatalogItem item in componentCatalog {
        if item.id.toUpperAscii() == componentType.toUpperAscii() {
            return {
                id: "step-" + componentType.toLowerAscii() + "-" + instanceNumber.toString(),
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

    // Allow an empty plan only when there are no components
    // and no clarification is required.
    if selection.plan.trim().length() == 0 {
        if selection.components.length() > 0 {
            return error("The agent returned an empty workflow plan.");
        }

        if (selection.clarification ?: "").trim().length() > 0 {
            return error("The agent returned an empty workflow plan for a clarification request.");
        }

        // Unrelated request: no plan, no clarification, no components.
        return;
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