import os
import xml.etree.ElementTree as ET
import json

def get_name(item):
    name_elem = item.find("Properties/string[@name='Name']")
    if name_elem is not None and name_elem.text is not None:
        return name_elem.text
    cls = item.attrib.get('class')
    return cls if cls else "Unknown"

def get_source(item):
    source_elem = item.find("Properties/ProtectedString[@name='Source']")
    if source_elem is not None and source_elem.text is not None:
        return source_elem.text
    return ""

def sanitize_name(name):
    # Rojo can handle spaces, but let's make sure it doesn't have characters that are illegal on file systems
    for char in ['/', '\\', ':', '*', '?', '"', '<', '>', '|']:
        name = name.replace(char, '_')
    return name

def get_script_extension(cls):
    if cls == 'LocalScript':
        return '.client.lua'
    elif cls == 'Script':
        return '.server.lua'
    elif cls == 'ModuleScript':
        return '.lua'
    return '.lua'

def has_child_items(item):
    for child in item:
        if child.tag == 'Item':
            return True
    return False

def extract_node(item, parent_path):
    cls = item.attrib.get('class')
    name = sanitize_name(get_name(item))

    is_script = cls in ('Script', 'LocalScript', 'ModuleScript')

    # We only care about scripts, folders, and models/services that contain scripts.
    # But to extract cleanly, we can build the folder hierarchy for children.

    current_path = os.path.join(parent_path, name)

    # If it is a script:
    if is_script:
        source_code = get_source(item)
        has_children = has_child_items(item)

        if has_children:
            # According to Rojo, a script with children is represented as:
            # folder_name/init.lua (for ModuleScript)
            # folder_name/init.client.lua (for LocalScript)
            # folder_name/init.server.lua (for Script)
            os.makedirs(current_path, exist_ok=True)
            suffix = get_script_extension(cls)
            init_name = f"init{suffix}"
            file_path = os.path.join(current_path, init_name)
            with open(file_path, 'w', encoding='utf-8') as f:
                f.write(source_code)

            # Extract its children inside this folder
            for child in item:
                if child.tag == 'Item':
                    extract_node(child, current_path)
        else:
            # Regular script without children: represented as a file
            suffix = get_script_extension(cls)
            file_path = os.path.join(parent_path, f"{name}{suffix}")
            os.makedirs(parent_path, exist_ok=True)
            with open(file_path, 'w', encoding='utf-8') as f:
                f.write(source_code)

    else:
        # For non-script items (Folders, Models, etc.), we only traverse them if they have any descendant scripts.
        # This keeps the extracted repository clean, containing only scripts and their container hierarchy.
        def has_descendant_script(node):
            node_cls = node.attrib.get('class')
            if node_cls in ('Script', 'LocalScript', 'ModuleScript'):
                return True
            for child in node:
                if child.tag == 'Item':
                    if has_descendant_script(child):
                        return True
            return False

        if has_descendant_script(item):
            os.makedirs(current_path, exist_ok=True)
            for child in item:
                if child.tag == 'Item':
                    extract_node(child, current_path)

def generate_default_project_json():
    project = {
        "name": "FishTheFishies",
        "tree": {
            "$className": "DataModel",
            "Workspace": {
                "$path": "src/Workspace"
            },
            "ReplicatedStorage": {
                "$path": "src/ReplicatedStorage"
            },
            "ServerScriptService": {
                "$path": "src/ServerScriptService"
            },
            "StarterPlayer": {
                "StarterPlayerScripts": {
                    "$path": "src/StarterPlayer/StarterPlayerScripts"
                }
            }
        }
    }
    with open('default.project.json', 'w', encoding='utf-8') as f:
        json.dump(project, f, indent=4)

def main():
    print("Parsing FishTheFishies.rbxlx...")
    tree = ET.parse('FishTheFishies.rbxlx')
    root = tree.getroot()

    print("Extracting scripts into 'src/' folder...")
    os.makedirs('src', exist_ok=True)

    # We only care about top-level services that contain scripts
    for item in root:
        if item.tag == 'Item':
            cls = item.attrib.get('class')
            if cls in ('Workspace', 'ReplicatedStorage', 'ServerScriptService', 'StarterPlayer'):
                extract_node(item, 'src')

    print("Generating default.project.json...")
    generate_default_project_json()

    print("Extraction complete!")

if __name__ == "__main__":
    main()
