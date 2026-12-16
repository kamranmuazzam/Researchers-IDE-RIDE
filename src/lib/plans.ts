export type PlanName = "Free" | "Plus" | "Pro" | "Ultra";

export interface PlanTierInfo {
  name: PlanName;
  monthlyPrice: string;
  yearlyPrice: string;
  allowanceLabel: string;
  featuresLabel: string;
  highlights: string[];
  locked?: boolean;
  adminSummary: string;
}

export const PLAN_TIERS: PlanTierInfo[] = [
  {
    name: "Free",
    monthlyPrice: "Free",
    yearlyPrice: "Free",
    allowanceLabel: "Starter quota",
    featuresLabel: "7 searches/week · Abstract synthesis",
    highlights: [
      "7 paper searches per week (resets Mon 00:00 UTC)",
      "Fast abstract Consensus synthesis & Evidence Meter",
      "Save Open Access PDFs directly to your project",
      "Literature Review, Outline & Citation Check workflows",
    ],
    locked: true,
    adminSummary: "Free · 500K/day · 7 searches/wk · Abstracts only",
  },
  {
    name: "Plus",
    monthlyPrice: "$10 / mo",
    yearlyPrice: "$100 / yr",
    allowanceLabel: "Free + 2x use",
    featuresLabel: "10 searches/day · Up to 3 full PDFs",
    highlights: [
      "10 paper searches per day (resets 00:00 UTC)",
      "Deep Consensus verification up to 3 open full-text PDFs",
      "Methodology Design, Quantitative Stats & Manuscript Drafting",
      "Peer Review Simulator & Revision Coach workflows",
    ],
    adminSummary: "$10/mo ($100/yr) · 666.7K/day · 10 searches/day · 3 PDFs",
  },
  {
    name: "Pro",
    monthlyPrice: "$20 / mo",
    yearlyPrice: "$200 / yr",
    allowanceLabel: "4x use",
    featuresLabel: "Unlimited searches · 20-PDF depth · Graph",
    highlights: [
      "Unlimited paper searches & full 0–20 PDF depth slider",
      "Obsidian Knowledge & Theme Graph visualization",
      "Qualitative Coding & Offline Audio/Video Transcription",
      "Offline On-Device AI Engine & Full Paper Pipeline",
    ],
    adminSummary: "$20/mo ($200/yr) · 2M/day · Unlimited · 20 PDFs · Graph · Offline",
  },
  {
    name: "Ultra",
    monthlyPrice: "$50 / mo",
    yearlyPrice: "$500 / yr",
    allowanceLabel: "8x use",
    featuresLabel: "All Pro features · Humanize Writing",
    highlights: [
      "Highest daily & weekly research allowance (8x Starter)",
      "Unlimited paper searches & 20-PDF deep verification",
      "Humanize Writing (AI Detection Off) for natural PDFs",
      "All Graph, Qualitative, Offline & Full Manuscript workflows",
    ],
    adminSummary: "$50/mo ($500/yr) · 2M/day (8x tier) · Unlimited · Humanize",
  },
];
