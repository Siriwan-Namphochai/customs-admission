import { createHash } from "node:crypto";

const uuidNamespace = Buffer.from("c8d3885a88b84c8da8bc62f8403a4271", "hex");

export const customsExamSetId = "f96c58d7-2e61-4d3e-80f3-066e9d8b2100";

export function stableUuid(value) {
  const hash = createHash("sha1")
    .update(Buffer.concat([uuidNamespace, Buffer.from(value, "utf8")]))
    .digest();
  const bytes = Buffer.from(hash.subarray(0, 16));
  bytes[6] = (bytes[6] & 0x0f) | 0x50;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  const hex = bytes.toString("hex");
  return `${hex.slice(0, 8)}-${hex.slice(8, 12)}-${hex.slice(12, 16)}-${hex.slice(16, 20)}-${hex.slice(20)}`;
}

export function topicGroupKey(category, topic) {
  return `${category}\u0000${topic}`;
}

export function createTopicGroupMap(groups) {
  const ids = new Set();
  const topicGroups = new Map();

  for (const group of groups) {
    if (
      typeof group.id !== "string" ||
      !group.id.trim() ||
      ids.has(group.id) ||
      typeof group.category !== "string" ||
      typeof group.label !== "string" ||
      !Array.isArray(group.topics) ||
      group.topics.length === 0
    ) {
      throw new Error("Topic groups must have unique IDs and complete metadata");
    }

    ids.add(group.id);
    for (const topic of group.topics) {
      if (typeof topic !== "string" || !topic.trim()) {
        throw new Error(`Topic group ${group.id} has an invalid topic`);
      }

      const key = topicGroupKey(group.category, topic);
      if (topicGroups.has(key)) {
        throw new Error(`Topic ${topic} is assigned to multiple groups`);
      }
      topicGroups.set(key, group.id);
    }
  }

  return topicGroups;
}
