/** What I write about. Every post names one of these as its `topic`. */
export const TOPICS = {
  agents: {
    name: 'AI agents',
    text: 'Agentic flows that plan, build and review code, and the checks that keep them honest',
  },
  platforms: {
    name: 'Developer platforms',
    text: 'Backstage, and services that build, release and scale on their own',
  },
  delivery: {
    name: 'CI and security',
    text: 'GitHub Actions, short-lived credentials and faster pipelines',
  },
  linux: {
    name: 'Linux',
    text: 'Chasing hardware and audio problems down to their root cause',
  },
};
export type Topic = keyof typeof TOPICS;
