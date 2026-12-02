/*
 * Copyright (c) 2019, Dylam De La Torre, (DyXel)
 * Copyright (c) 2019-2025, Edoardo Lolletti (edo9300) <edoardo762@gmail.com>
 *
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */
#ifndef OCGAPI_H
#define OCGAPI_H
#include "ocgapi_types.h"

#ifdef __cplusplus
#define EXTERN_C extern "C"
#else
#define EXTERN_C
#endif

#if defined(OCGCORE_EXPORT_FUNCTIONS)
#if defined(_WIN32)
#define OCGAPI EXTERN_C __declspec(dllexport)
#else
#define OCGAPI EXTERN_C __attribute__ ((visibility ("default")))
#endif
#else
#define OCGAPI EXTERN_C
#endif

/*** CORE INFORMATION ***/
OCGAPI void OCG_GetVersion(int* major, int* minor);

/*** DUEL CREATION AND DESTRUCTION ***/
OCGAPI int OCG_CreateDuel(OCG_Duel* out_ocg_duel, const OCG_DuelOptions* options_ptr);
OCGAPI void OCG_DestroyDuel(OCG_Duel ocg_duel);
OCGAPI void OCG_DuelNewCard(OCG_Duel ocg_duel, const OCG_NewCardInfo* info_ptr);
OCGAPI void OCG_StartDuel(OCG_Duel ocg_duel);

/*** DUEL PROCESSING AND QUERYING ***/
OCGAPI int OCG_DuelProcess(OCG_Duel ocg_duel);
OCGAPI void* OCG_DuelGetMessage(OCG_Duel ocg_duel, uint32_t* length);
OCGAPI void OCG_DuelSetResponse(OCG_Duel ocg_duel, const void* buffer, uint32_t length);
OCGAPI int OCG_LoadScript(OCG_Duel ocg_duel, const char* buffer, uint32_t length, const char* name);

OCGAPI uint32_t OCG_DuelQueryCount(OCG_Duel ocg_duel, uint8_t team, uint32_t loc);
OCGAPI void* OCG_DuelQuery(OCG_Duel ocg_duel, uint32_t* length, const OCG_QueryInfo* info_ptr);
OCGAPI void* OCG_DuelQueryLocation(OCG_Duel ocg_duel, uint32_t* length, const OCG_QueryInfo* info_ptr);
OCGAPI void* OCG_DuelQueryField(OCG_Duel ocg_duel, uint32_t* length);

/*** CROSSROADS ADDITION (not part of upstream ocgcore) ***/
/* Re-deal what one player cannot see of the other, for a search that must not peek.
 * hidden_team: whose hidden cards are re-dealt (their hand, their Deck, and with the flags
 * below their face-down cards that were never face-up). Cards trade places only with cards
 * of the same owner that are just as hidden, so every public fact stays true.
 * flags: 1 hand, 2 face-down monsters, 4 Set Spells/Traps, 8 shuffle both Decks, 16 new random seed. */
OCGAPI void OCG_DuelDeterminize(OCG_Duel ocg_duel, uint8_t hidden_team, const uint64_t* seed, uint32_t flags);
/* CROSSROADS (0.99.0), Tag Duels: the hand of a team's waiting duelist (list 0 = the first one
 * waiting). Writes up to `max` card codes to `out`; returns how many there are. */
OCGAPI uint32_t OCG_DuelTagHand(OCG_Duel ocg_duel, uint8_t team, uint32_t list, uint32_t* out, uint32_t max);

#undef OCGAPI
#undef EXTERN_C

#endif /* OCGAPI_H */
