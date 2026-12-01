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
    string description = "Available UI components:\n\n" +
        "HTTP:\n" +
        "Purpose: Communicate with external APIs and web services.\n" +
        "Select when the user wants to fetch, retrieve, or send data to an external service.\n\n" +
        "TRANSFORM:\n" +
        "Purpose: Transform, map, convert, or modify data.\n" +
        "Select when the user wants to change data formats, map fields, or process data.\n\n" +
        "DATABASE:\n" +
        "Purpose: Store, retrieve, or query persistent data.\n" +
        "Select when the user wants to save, insert, or retrieve data from a database.";

    return description;
}

