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
  linux: {
    name: 'Linux',
    text: 'Bringing a 12-year-old MacBook Pro back to life, with Claude on the drivers',
  },
  hardware: {
    name: 'Hardware',
    text: 'Getting devices to talk when nobody wrote down how, starting with a meat thermometer',
  },
};
export type Topic = keyof typeof TOPICS;
