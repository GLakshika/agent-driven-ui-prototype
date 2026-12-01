function getCatalogDescription() returns string {
    string description = "Available UI components:\n\n";

    foreach CatalogItem item in componentCatalog {
        description += "Component: " + item.id + "\n";
        description += "Purpose: " + item.description + "\n";
        description += "Selection guidance: " + item.selectionHint + "\n";
        description += "UI title: " + item.ui.title + "\n";
        description += "Available fields:\n";

        foreach UiField 'field in item.ui.fields {
            description += "- " + 'field.name + " (" + 'field.label + ", type: " + 'field.'type + ")\n";
        }

        description += "\n";
    }

    return description;
}

