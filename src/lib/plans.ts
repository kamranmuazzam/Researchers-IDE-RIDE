export type PlanName = "Free" | "Plus" | "Pro" | "Ultra";

export interface PlanTierInfo {
  name: PlanName;
  monthlyPrice: string;
  yearlyPrice: string;
  allowanceLabel: string;
  featuresLabel: string;
  locked?: boolean;
  adminSummary: string;
}

export const PLAN_TIERS: PlanTierInfo[] = [
  {
    name: "Free",
    monthlyPrice: "Free",
    yearlyPrice: "Free",
    allowanceLabel: "Starter quota",
    featuresLabel: "Resets daily at 00:00 UTC",
    locked: true,
    adminSummary: "Free · 500K/day · 5M/wk",
  },
  {
    name: "Plus",
    monthlyPrice: "$10 / mo",
    yearlyPrice: "$100 / yr",
    allowanceLabel: "Free + 2x use",
    featuresLabel: "Resets daily at 00:00 UTC",
    adminSummary: "$10/mo ($100/yr) · 666.7K/day · 6.67M/wk",
  },
  {
    name: "Pro",
    monthlyPrice: "$20 / mo",
    yearlyPrice: "$200 / yr",
    allowanceLabel: "4x use",
    featuresLabel: "Graph Index · Multi-paper synthesis",
    adminSummary: "$20/mo ($200/yr) · 2M/day · 20M/wk · Graph Index",
  },
  {
    name: "Ultra",
    monthlyPrice: "$50 / mo",
    yearlyPrice: "$500 / yr",
    allowanceLabel: "8x use",
    featuresLabel: "Graph Index · Humanize Writing",
    adminSummary: "$50/mo ($500/yr) · 2M/day · 20M/wk · Graph + Humanize",
  },
];
