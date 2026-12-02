
import { useState } from "react";
import "./App.css";

interface UiField {
  name: string;
  label: string;
  type: string;
}

interface ComponentResponse {
  id: string;
  component: string;
  reason: string;
  ui: {
    title: string;
    fields: UiField[];
  };
}

interface WorkflowPlan {
  name: string;
  steps: string[];
}

interface GenerateResponse {
  message: string;
  plan: string;
  clarification: string;
  workflow: WorkflowPlan;
  components: ComponentResponse[];
}

function App() {
  const [prompt, setPrompt] = useState("");
  const [result, setResult] = useState<GenerateResponse | null>(null);
  const [loading, setLoading] = useState(false);
  const [configurations, setConfigurations] = useState<Record<string, Record<string, string>>>({});
  const [savedComponents, setSavedComponents] = useState<Record<string, boolean>>({});
  const [savedData, setSavedData] = useState<Record<string, Record<string, string>>>({});
  const [workflowPrompt, setWorkflowPrompt] = useState("");
  const [pendingClarification, setPendingClarification] = useState<{
    originalPrompt: string;
    question: string;
  } | null>(null);

  const handleSaveConfiguration = (componentId: string) => {
    setSavedData((prev) => ({
      ...prev,
      [componentId]: { ...configurations[componentId] },
    }));

    setSavedComponents((prev) => ({
      ...prev,
      [componentId]: true,
    }));
  };

  const handleFieldChange = (
    componentId: string,
    fieldName: string,
    value: string
  ) => {
    setConfigurations((prev) => ({
      ...prev,
      [componentId]: {
        ...prev[componentId],
        [fieldName]: value,
      },
    }));
  };

  const handleRemoveComponent = (componentId: string) => {
    setResult((prev) =>
      prev
        ? (() => {
            const components = prev.components.filter(
              (component) => component.id !== componentId
            );

            return {
              ...prev,
              components,
              workflow: {
                ...prev.workflow,
                steps: components.map((component) => component.component),
              },
            };
          })()
        : prev
    );

    setConfigurations((prev) => {
      const updated = { ...prev };
      delete updated[componentId];
      return updated;
    });

    setSavedComponents((prev) => {
      const updated = { ...prev };
      delete updated[componentId];
      return updated;
    });

    setSavedData((prev) => {
      const updated = { ...prev };
      delete updated[componentId];
      return updated;
    });
  };

  const handleMoveComponent = (componentId: string, direction: "up" | "down") => {
    setResult((prev) => {
      if (!prev) return prev;

      const components = [...prev.components];
      const currentIndex = components.findIndex(
        (component) => component.id === componentId
      );

      if (currentIndex === -1) return prev;

      const newIndex =
        direction === "up" ? currentIndex - 1 : currentIndex + 1;

      if (newIndex < 0 || newIndex >= components.length) {
        return prev;
      }

      [components[currentIndex], components[newIndex]] = [
        components[newIndex],
        components[currentIndex],
      ];

      return {
        ...prev,
        components,
        workflow: {
          ...prev.workflow,
          steps: components.map((component) => component.component),
        },
      };
    });
  };

  
  async function generateUI() {
    if (!prompt.trim()) return;

    setLoading(true);

    try {
      // Combine the original request with the user's clarification answer
      const requestPrompt = pendingClarification
        ? `${pendingClarification.originalPrompt}\n\nAdditional information: ${prompt.trim()}`
        : prompt.trim();

      const response = await fetch("/api/generate", {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
        },
        body: JSON.stringify({ prompt: requestPrompt }),
      });

      const data: GenerateResponse = await response.json();

      setResult(data);
      setWorkflowPrompt(requestPrompt);

      // Remember the original request if another clarification is needed
      if (data.clarification?.trim()) {
        setPendingClarification({
          originalPrompt: requestPrompt,
          question: data.clarification,
        });
      } else {
        setPendingClarification(null);
      }

      setPrompt("");
    } catch (error) {
      alert("Could not connect to Ballerina backend.");
      console.error(error);
    } finally {
      setLoading(false);
    }
  }

  return (
    <div className="app">
      <header className="header">
        <h1>Integration Workspace</h1>
        <span className="status">Prototype</span>
      </header>

      <div className="workspace">
        <section className="chat-panel">
          <h2>Integration Assistant</h2>

          <p className="description">
            Describe the integration component you want to configure.
          </p>

          <div className="examples">
            <p>Try:</p>
            <button onClick={() => setPrompt("http")}>HTTP</button>
            <button onClick={() => setPrompt("database")}>Database</button>
            <button onClick={() => setPrompt("transform")}>Transform</button>
          </div>

          {pendingClarification && (
            <div className="clarification-input-message">
              <strong>Answer the assistant's question</strong>
              <p>{pendingClarification.question}</p>
            </div>
          )}

          <textarea
            value={prompt}
            onChange={(e) => setPrompt(e.target.value)}
            placeholder={
              pendingClarification
                ? "Enter your clarification answer..."
                : "Describe what you want to build..."
            }
          />

          <button
            className="generate-button"
            onClick={generateUI}
            disabled={loading || !prompt.trim()}
          >
            {loading
              ? "Generating..."
              : pendingClarification
                ? "Submit Answer"
                : "Generate UI"}
          </button>
        </section>

        <section className="canvas-panel">
          <h2>Workspace</h2>

          {result && result.components.length > 0 && (
            <div className="workflow-header">
              <h3>{result.workflow.name}</h3>
              <p>{workflowPrompt}</p>
            </div>
          )}

          {!result || result.components.length === 0 ? (
            <div className="empty-state">
              <h3>Your workspace is empty</h3>

              <p>
                {result?.message ||
                  "Enter a request in the assistant to generate a configuration UI."}
              </p>

              {/* Display the clarification question when provided by the backend */}
              {result?.clarification?.trim() && (
                <div className="clarification-message">
                  <strong>Additional information needed:</strong>
                  <p>{result.clarification}</p>
                </div>
              )}
            </div>
          ) : (
            <div className="component-container">
              {result.components.map((component, index) => (
                <div className="flow-step" key={index}>
                  <div className="generated-ui">
                    <div className="component-badge">
                      {component.id} COMPONENT
                    </div>

                    <h3>{component.ui.title}</h3>

                    <div className="component-reason">
                      <strong>Why this component?</strong>
                      <p>{component.reason}</p>
                    </div>

                    <div className="reorder-buttons">
                      <button
                        onClick={() => handleMoveComponent(component.id, "up")}
                        disabled={index === 0}
                      >
                        ↑ Move Up
                      </button>

                      <button
                        onClick={() => handleMoveComponent(component.id, "down")}
                        disabled={index === result.components.length - 1}
                      >
                        ↓ Move Down
                      </button>
                    </div>

                    <button
                      className="remove-button"
                      onClick={() => handleRemoveComponent(component.id)}
                    >
                      Remove Component
                    </button>

                    <form>
                      {component.ui.fields.map((field) => (
                        <div className="form-field" key={field.name}>
                          <label>{field.label}</label>

                          {field.type === "select" ? (
                            <select
                              value={configurations[component.id]?.[field.name] || ""}
                              onChange={(e) =>
                                handleFieldChange(
                                  component.id,
                                  field.name,
                                  e.target.value
                                )
                              }
                            >
                              <option value="">Select an option</option>
                              <option value="GET">GET</option>
                              <option value="POST">POST</option>
                              <option value="PUT">PUT</option>
                              <option value="DELETE">DELETE</option>
                            </select>
                          ) : (
                            <input
                              type={field.type}
                              value={configurations[component.id]?.[field.name] || ""}
                              placeholder={`Enter ${field.label.toLowerCase()}`}
                              onChange={(e) =>
                                handleFieldChange(
                                  component.id,
                                  field.name,
                                  e.target.value
                                )
                              }
                            />
                          )}
                        </div>
                      ))}
                    </form>

                    <button
                      className="save-button"
                      onClick={() => handleSaveConfiguration(component.id)}
                    >
                      Save Configuration
                    </button>

                    {savedComponents[component.id] && (
                      <div className="saved-summary">
                        <p className="saved-message">Configuration Saved</p>
                        <h4>Saved Details</h4>

                        {Object.entries(savedData[component.id] || {}).map(
                          ([key, value]) => (
                            <div className="saved-item" key={key}>
                              <strong>{key}:</strong> {value || "Not entered"}
                            </div>
                          )
                        )}
                      </div>
                    )}
                  </div>

                  {index < result.components.length - 1 && (
                    <div className="flow-connector">
                      <span>↓</span>
                    </div>
                  )}
                </div>
              ))}
            </div>
          )}
        </section>
      </div>
    </div>
  );
}

export default App;
