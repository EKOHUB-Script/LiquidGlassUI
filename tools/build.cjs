// node tools/build.cjs  —  no packages, network calls or account credentials required.
const fs = require("node:fs")
const path = require("node:path")
const assert = require("node:assert/strict")
const {createHash} = require("node:crypto")

const root = path.resolve(__dirname, "..")
const read = file => fs.readFileSync(path.join(root, file), "utf8").replace(/\r\n/g, "\n")
const library = read("src/LiquidGlass.luau")
const version = library.match(/Glass\s*=\s*\{Version = "([\d.]+)"/)[1]
const loader = 'local Glass = loadstring(game:HttpGet("https://ekoobf.xyz/LiquidGlassUI"))()'
const localImport = 'local Glass = require(game:GetService("ReplicatedStorage"):WaitForChild("LiquidGlass"))'
const xml = body => '<roblox version="4"><External>null</External><External>nil</External>' + body + '</roblox>\n'
const item = (kind, name, id, body = "", extra = "") =>
    `<Item class="${kind}" referent="RBX${id}"><Properties><string name="Name">${name}</string>${extra}</Properties>${body}</Item>`
const script = (kind, name, id, source, children = "") =>
    item(kind, name, id, children, '<ProtectedString name="Source"><![CDATA[' +
        source.replaceAll("]]>", "]]]]><![CDATA[>") + "]]></ProtectedString>")
const moduleCode = script("ModuleScript", "LiquidGlass", "Library", library)

function sources(language) {
    const prefix = language === "ko" ? "examples/ko/" : "examples/"
    const remote = read(prefix + "Example.luau")
    const settings = read(prefix + "Settings.client.luau")
    assert.equal(remote.split("\n")[0], loader)
    assert.equal(settings.split("\n")[0], localImport)
    return {
        example: remote.replace(loader, localImport),
        settings,
        standalone: settings.replace(localImport, "local Glass = (function()\n" + library + "end)()"),
    }
}

function playground(controller = read("tools/Playground.client.luau"), server = "", inside = "") {
    let demos = ""
    for (const lang of ["en", "ko"]) {
        const {settings, example} = sources(lang)
        demos += script("ModuleScript", lang + "Settings", lang + "Settings", settings + "\nreturn window\n")
        demos += script("ModuleScript", lang + "Example", lang + "Example", example)
    }
    const localScript = script("LocalScript", "Playground", "Launch", controller, demos)
    const player = item("StarterPlayer", "StarterPlayer", "Player",
        item("StarterPlayerScripts", "StarterPlayerScripts", "Client", localScript))
    return xml(require("./courtyard.cjs") +
        item("ReplicatedStorage", "ReplicatedStorage", "Storage", moduleCode + inside) +
        server + player)
}

if (require.main === module) {
    assert.equal(library.trimEnd().split("\n").pop(), "return Glass")
    const output = {
        "README.txt": read("tools/package.txt"),
        "LiquidGlass.luau": library,
        "LiquidGlass.rbxmx": xml(moduleCode),
        "LiquidGlassUI.rbxlx": playground(),
        "GlassProfiles.server.luau": read("extras/GlassProfiles.server.luau"),
        "Smoke.client.luau": read("tests/Smoke.client.luau"),
        "LICENSE": read("LICENSE"),
    }
    for (const lang of ["en", "ko"]) {
        const {example, standalone, settings} = sources(lang)
        output[lang + "/Example.client.luau"] = example
        output[lang + "/Settings.client.luau"] = settings
        output[lang + "/QuickStart.client.luau"] = standalone
    }
    const checksums = []
    for (const [file, data] of Object.entries(output)) {
        if (file.endsWith(".rbxlx") || file.endsWith(".rbxmx") || file.endsWith(".luau")) {
            assert(!data.includes("loadstring(") && !data.includes("game:HttpGet("), "Remote code in " + file)
        }
        const dest = path.join(root, "dist", file)
        fs.mkdirSync(path.dirname(dest), {recursive: true})
        fs.writeFileSync(dest, data)
        checksums.push(createHash("sha256").update(data).digest("hex") + "  " + file)
    }
    fs.writeFileSync(path.join(root, "dist", "SHA256SUMS"), checksums.join("\n") + "\n")
    console.log("Built Liquid Glass UI " + version + " in dist/")
}

module.exports = {playground, sources, script, item, xml, read, moduleCode}
