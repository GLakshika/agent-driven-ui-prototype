import ballerina/http;

configurable string groqApiKey = ?;

type ChatMessage record {
    string role;
    string content;
};

type ChatChoice record {
    ChatMessage message;
};

type ChatCompletionResponse record {
    ChatChoice[] choices;
};

function callLLM(string prompt) returns json|error {
    http:Client clients = check new ("https://api.groq.com");

    http:Request request = new;
    request.setHeader("Authorization", "Bearer " + groqApiKey);
    request.setHeader("Content-Type", "application/json");

    json payload = {
        model: "openai/gpt-oss-120b",
        messages: [
            {
                role: "user",
                content: prompt
            }
        ],
        response_format: {
            "type": "json_object"
        }
    };

    request.setJsonPayload(payload);

    http:Response response = check clients->post("/openai/v1/chat/completions", request);

    json responseBody = check response.getJsonPayload();

    if response.statusCode < 200 || response.statusCode >= 300 {
        return error(
            "Groq API request failed. HTTP status: " +
            response.statusCode.toString() +
            ". Response: " +
            responseBody.toJsonString()
        );
    }

    return responseBody;
}


function buildComponentSelectionPrompt(string userPrompt) returns string {
    string catalog = getCatalogDescription();

    string prompt = "You are an integration workflow planning agent.\n\n" +
        catalog + "\n\n" +
        "User request:\n" + userPrompt + "\n\n" +
        "Your task:\n" +
        "1. Understand the user's intended integration workflow.\n" +
        "2. Identify the required components from the available catalog.\n" +
        "3. Briefly describe the intended workflow in the plan field.\n" +
        "4. Arrange selected components in the correct execution order.\n" +
        "5. Select components based on the user's stated operations and data sources or destinations.\n" +
        "6. Distinguish workflow information from configuration information.\n" +
        "7. Workflow information describes WHAT the user wants to do and which systems or operations are involved.\n" +
        "8. Configuration information includes API URLs, HTTP methods, headers, authentication details, file paths, database hosts, ports, usernames and passwords.\n" +
        "9. NEVER ask for configuration information before selecting components. These details will be collected later through the generated UI components.\n" +
        "10. For example, 'Fetch employee details from an external REST API' is sufficient to select the HTTP component. Do not ask for the API URL or headers.\n" +
        "11. Similarly, if the user asks to read a file or save data to a database, select the corresponding catalog components even if file paths or database connection details are missing.\n" +
        "12. Ask for clarification only when essential workflow-level information is missing and the intended components cannot be determined confidently.\n" +
        "13. For example, 'I want to process some data' is ambiguous because the data source and intended processing or destination are unknown.\n" +
        "14. For ambiguous requests, return an empty components array and one concise clarification question.\n" +
        "15. If the request is clearly unrelated to the available integration components, return an empty components array and leave clarification empty.\n" +
        "16. If the request is sufficiently clear, select the required components and leave clarification empty.\n" +
        "17. Include a concise reason for every selected component.\n" +
        "18. Never invent components outside the provided catalog.\n" +
        "19. Always include plan, clarification and components fields.\n" +
        "20. Return valid JSON only. Do not include markdown or explanations outside JSON.\n\n" +
        "Required JSON format:\n" +
        "{\"plan\":\"Brief workflow plan\",\"clarification\":\"Question if clarification is needed, otherwise empty string\",\"components\":[{\"type\":\"HTTP\",\"reason\":\"reason\"}]}\n\n" +
        "Requests that are greetings or general conversation, such as 'Hello', 'Hi', 'Good morning' or 'How are you?', are not integration workflows.\n" +
        "For greetings and unrelated general conversation, return an empty components array and leave clarification empty.\n" +
        "Do not ask integration-related clarification questions unless the user has expressed an intention to create or perform an integration workflow.\n" +
        "The components array must follow execution order.";
        

    return prompt;
}

function selectComponentsWithLLM(string userPrompt) returns json|error {
    string prompt = buildComponentSelectionPrompt(userPrompt);

    json response = check callLLM(prompt);

    ChatCompletionResponse chatCompletion =
        check response.cloneWithType();

    // Check whether the LLM returned any choices.
    if chatCompletion.choices.length() == 0 {
        return error("The LLM returned an empty response.");
    }

    // Extract the response content.
    string content = chatCompletion.choices[0].message.content;

    // Check whether the response content is empty.
    if content.trim().length() == 0 {
        return error("The LLM returned empty content.");
    }

    // Parse the JSON returned by the LLM.
    json selections = check content.fromJsonString();

    return selections;
}