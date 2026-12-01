function getHttpComponent() returns ComponentResponse {
    return {
        id: "step-1",
        component: "HTTP",
        reason: "Selected to retrieve data from an external API.",
        ui: {
            title: "HTTP Request Configuration",
            fields: [
                {name: "method", label: "HTTP Method", 'type: "select"},
                {name: "url", label: "Endpoint URL", 'type: "text"},
                {name: "headers", label: "Headers", 'type: "text"}
            ]
        }
    };
}

function getTransformComponent() returns ComponentResponse {
    return {
        id:"step-2",
        component: "TRANSFORM",
        reason: "Selected to transform the retrieved data into the required structure.",
        ui: {
            title: "Data Transformation",
            fields: [
                {name: "source", label: "Source Data", 'type: "text"},
                {name: "target", label: "Target Structure", 'type: "text"}
            ]
        }
    };
}

function getDatabaseComponent() returns ComponentResponse {
    return {
        id:"step-3",
        component: "DATABASE",
        reason: "Selected to store the processed data in a database.",
        ui: {
            title: "Data Configuration",
            fields: [
                        {name: "host", label: "Database Host", 'type: "text"},
                        {name: "port", label: "Port", 'type: "number"},
                        {name: "database", label: "Database Name", 'type: "text"},
                        {name: "username", label: "Username", 'type: "text"}
                    ]
        }
    };
}

function getCatalogDescription() returns string {
    string description = "Available UI components:\n\n";

    foreach CatalogItem item in componentCatalog {
        description += item.id + ":\n";
        description += "Purpose: " + item.description + "\n";
        description += "Selection guidance: " + item.selectionHint + "\n\n";
    }

    return description;
}

