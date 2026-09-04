import {
  ResolvedEntity,
  SpecialDiet,
  SpecialReagent,
  StomachWhitelistField,
} from './types';

export type ResolvedSpecials = readonly Special[];

export interface Special {
  readonly mask: number;
  readonly hint: string;
  readonly color: string;
  readonly filterName: string;
  readonly filterSummary: string;
  readonly entityMatches: (ent: ResolvedEntity) => boolean;
}

// Hard limitation imposed by JS bitwise operations: we're limited to 32 bits,
// and in most cases it's *signed*. Setting this to 31 makes things less likely
// to fail for stupid reasons.
const MAX_COUNT = 31;

export const resolveSpecials = (
  allEntities: ReadonlyMap<string, ResolvedEntity>,
  diets: readonly SpecialDiet[],
  reagents: readonly SpecialReagent[]
): ResolvedSpecials => {
  const totalCount = diets.length + reagents.length;
  if (totalCount >= MAX_COUNT) {
    throw new Error(
      `Can't have more than ${
        MAX_COUNT
      } special diets and special reagents in total; got ${
        totalCount
      }`
    );
  }

  let result: Special[] = [];

  for (const diet of diets) {
    // If we get this far, then the we *know* the organ must exist.
    const { stomach } = allEntities.get(diet.organ)!;
    const kind = diet.whitelist ?? 'special';

    // An absent whitelist and an empty one are equally useless - both produce
    // a filter that matches nothing at all - so reject them together, naming
    // the field that needs fixing. Wayfarer comments out the reptilian
    // stomach's `specialDigestible`, for example, which used to silently
    // resolve to a dead filter.
    const whitelist = stomach?.[kind];
    if (
      !whitelist ||
      whitelist.tags.length === 0 && whitelist.components.length === 0
    ) {
      throw new Error(
        `Organ ${diet.organ} has no ${
          StomachWhitelistField[kind]
        } tags or components to filter by`
      );
    }

    const digestibleTags = whitelist.tags;
    const digestibleComps = whitelist.components;
    const excludeReagents =
      diet.excludeFoodsWith &&
      new Set(diet.excludeFoodsWith);
    const mask = 1 << result.length;
    result.push({
      mask,
      hint: diet.hint,
      color: diet.color,
      filterName: diet.filterName,
      filterSummary: diet.filterSummary,
      entityMatches: ent =>
        (
          digestibleTags.some(t => ent.tags.has(t)) ||
          digestibleComps.some(c => ent.components.has(c))
        ) && (
          // There are no reagents to exclude, or...
          excludeReagents == null ||
          // ... all excluded reagents are absent from ent.reagents
          excludeReagents.isDisjointFrom(ent.reagents)
        ),
    });
  }

  for (const reagent of reagents) {
    const mask = 1 << result.length;
    result.push({
      mask,
      hint: reagent.hint,
      color: reagent.color,
      filterName: reagent.filterName,
      filterSummary: reagent.filterSummary,
      entityMatches: ent => ent.reagents.has(reagent.id),
    });
  }

  return result;
};
