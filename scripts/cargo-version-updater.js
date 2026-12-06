const PACKAGE_HEADER_REGEXP = /^[ \t]*\[package\][ \t]*(?:#.*)?\r?\n/m;
const NEXT_SECTION_REGEXP = /^[ \t]*\[[^\]\r\n]+\][ \t]*(?:#.*)?$/m;
const VERSION_LINE_REGEXP = /^([ \t]*version[ \t]*=[ \t]*")([^"]+)(")/m;

const splitPackageSection = function (contents) {
    const headerMatch = PACKAGE_HEADER_REGEXP.exec(contents);
    if (!headerMatch) {
        throw new Error("Version key not found!");
    }
    const bodyStart = headerMatch.index + headerMatch[0].length;
    const rest = contents.slice(bodyStart);
    const nextSection = NEXT_SECTION_REGEXP.exec(rest);
    const bodyEnd = nextSection ? bodyStart + nextSection.index : contents.length;
    return {
        before: contents.slice(0, bodyStart),
        body: contents.slice(bodyStart, bodyEnd),
        after: contents.slice(bodyEnd),
    };
};

const readVersion = function (contents) {
    const { body } = splitPackageSection(contents);
    const versionMatch = body.match(VERSION_LINE_REGEXP);
    if (!versionMatch) {
        throw new Error("Version key not found!");
    }
    return versionMatch[2];
};

const writeVersion = function (contents, version) {
    const { before, body, after } = splitPackageSection(contents);
    if (!VERSION_LINE_REGEXP.test(body)) {
        throw new Error("Version key not found!");
    }
    const updatedBody = body.replace(
        VERSION_LINE_REGEXP,
        (_line, prefix, _oldVersion, suffix) => `${prefix}${version}${suffix}`,
    );
    return `${before}${updatedBody}${after}`;
};

module.exports = {readVersion, writeVersion};
