/** The first three are on the front page. `post` is a post's address under /blog/. */
export const projects = [
  {
    name: 'Build engine',
    repo: 'Loomia-AI/build-engine',
    text: 'A software factory that takes a piece of work from an idea to a merged change. AI agents plan, build and review it, and tests decide what gets in.',
    post: '2026-12-30-open-sourcing-my-build-engine',
  },
  {
    name: 'Multi-deployment Backstage',
    repo: 'rgardam/multi-deployment-backstage',
    text: 'Backstage as separately built, released and scaled services behind one gateway, with the software catalog split across several instances.',
    post: 'run-backstage-as-multiple-services',
  },
  {
    name: 'PiFire',
    repo: 'rgardam/PiFire',
    text: 'My fork of the open source smoker controller. It reads the Inkbird INT-14-BW wireless thermometer, which has no public documentation.',
    post: '2026-04-20-claude-reverse-engineered-my-meat-thermometer',
  },
  {
    name: 'AirPods on Linux',
    repo: 'rgardam/airpods-linux-audio-fix',
    text: 'Stops AirPods and other Bluetooth headphones dropping out on Ubuntu. Found by Claude, on my 2013 MacBook Pro.',
    post: 'fix-bluetooth-audio-dropouts-linux',
  },
  {
    name: 'MacBook Pro 2013 on Ubuntu',
    repo: 'rgardam/mbp2013-ubuntu-broadcom',
    text: 'Claude’s fixes for the Wi-Fi driver that my 2013 MacBook Pro needs on Ubuntu.',
    post: '2026-04-14-claude-revived-my-old-macbook',
  },
  {
    name: 'AWS Swarmer',
    repo: 'rgardam/aws-swarmer',
    text: 'A Terraform module that deploys a working Docker Swarm cluster on AWS.',
  },
];
