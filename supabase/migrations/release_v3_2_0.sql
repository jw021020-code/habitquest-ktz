-- =============================================================================
-- HabitQuest KTZ — Release v3.2.0: Balanceamento de Itens, Builds & QoL
-- =============================================================================
-- 1. P0 Bugs: passiva treasure_hunter (+10% frag), crit family/assassin, Drop-Only price = 0
-- 2. Resgate wizard (16 Tomos/Orbes) + Forja 2M (+55%, custo 1.25x)
-- 3. Paridade Puras vs Híbridas: Primária +50% / Secundária +30%, hybridTax 0.96x
-- 4. Crit Hiperbólico + Overcap (+1%/1%, teto +25% exclusivo em Boss; Ouro travado 1.50x)
-- 5. Armoire 40 GP filtrado para stats > 0 + Baú Cosmético 20 GP + piso anti-arbitragem Loja
-- 6. 40 acessórios promovidos nos 4 slots secundários (slotScale 0.55, custo Forja 0.60x)
-- 7. Cartas de Universos: utilidade rebalanceada + Sinergia 2/3 (+4 attr) e 3/3 (+8 attr)
-- 8. Progressão: +5 pts bônus a cada 5 níveis (retroativo) + Reembolso Forja 75% permanente
--    (Sem concessão extra de Pergaminho de Redestino, conforme decisão do dono do jogo)
-- =============================================================================

begin;

-- -----------------------------------------------------------------------------
-- 1. Sincronização de Catálogos (game_gear_catalog & game_universe_cards)
-- -----------------------------------------------------------------------------

update public.game_gear_catalog set hero_class = 'wizard', str = 2, int = 22, con = 7, per = 13, price = 0, rarity = 'legendary' where id = 'weapon_wizard_6' and (hero_class is distinct from 'wizard' or str <> 2 or int <> 22 or con <> 7 or per <> 13 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'warrior', str = 15, int = 2, con = 9, per = 4, price = 0, rarity = 'legendary' where id = 'weapon_warrior_6' and (hero_class is distinct from 'warrior' or str <> 15 or int <> 2 or con <> 9 or per <> 4 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 22, int = 0, con = 0, per = 0, price = 0, rarity = 'epic' where id = 'weapon_special_0' and (hero_class is distinct from 'cosmetic' or str <> 22 or int <> 0 or con <> 0 or per <> 0 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 6, int = 6, con = 5, per = 5, price = 0, rarity = 'epic' where id = 'weapon_special_1' and (hero_class is distinct from 'cosmetic' or str <> 6 or int <> 6 or con <> 5 or per <> 5 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 13, int = 0, con = 0, per = 12, price = 0, rarity = 'legendary' where id = 'weapon_special_2' and (hero_class is distinct from 'cosmetic' or str <> 13 or int <> 0 or con <> 0 or per <> 12 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 9, int = 8, con = 8, per = 0, price = 0, rarity = 'legendary' where id = 'weapon_special_3' and (hero_class is distinct from 'cosmetic' or str <> 9 or int <> 8 or con <> 8 or per <> 0 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 13, int = 0, con = 0, per = 12, price = 0, rarity = 'legendary' where id = 'weapon_special_critical' and (hero_class is distinct from 'cosmetic' or str <> 13 or int <> 0 or con <> 0 or per <> 12 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 6, int = 6, con = 5, per = 5, price = 0, rarity = 'epic' where id = 'weapon_special_takeThis' and (hero_class is distinct from 'cosmetic' or str <> 6 or int <> 6 or con <> 5 or per <> 5 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 13, con = 0, per = 12, price = 140, rarity = 'rare' where id = 'weapon_special_taskwoodsLantern' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 13 or con <> 0 or per <> 12 or price <> 140 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 16, int = 0, con = 0, per = 0, price = 108, rarity = 'rare' where id = 'weapon_special_pageBanner' and (hero_class is distinct from 'cosmetic' or str <> 16 or int <> 0 or con <> 0 or per <> 0 or price <> 108 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 0, con = 16, per = 0, price = 108, rarity = 'rare' where id = 'weapon_special_skeletonKey' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 0 or con <> 16 or per <> 0 or price <> 108 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 16, con = 0, per = 0, price = 108, rarity = 'rare' where id = 'weapon_special_nomadsScimitar' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 16 or con <> 0 or per <> 0 or price <> 108 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 16, int = 0, con = 0, per = 0, price = 108, rarity = 'rare' where id = 'weapon_special_fencingFoil' and (hero_class is distinct from 'cosmetic' or str <> 16 or int <> 0 or con <> 0 or per <> 0 or price <> 108 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 17, int = 0, con = 0, per = 0, price = 108, rarity = 'rare' where id = 'weapon_special_tachi' and (hero_class is distinct from 'cosmetic' or str <> 17 or int <> 0 or con <> 0 or per <> 0 or price <> 108 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 11, int = 11, con = 10, per = 10, price = 0, rarity = 'legendary' where id = 'weapon_special_aetherCrystals' and (hero_class is distinct from 'cosmetic' or str <> 11 or int <> 11 or con <> 10 or per <> 10 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'warrior', str = 9, int = 1, con = 6, per = 3, price = 0, rarity = 'epic' where id = 'weapon_special_summer2015Warrior' and (hero_class is distinct from 'warrior' or str <> 9 or int <> 1 or con <> 6 or per <> 3 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'warrior', str = 9, int = 1, con = 6, per = 3, price = 0, rarity = 'epic' where id = 'weapon_special_fall2015Warrior' and (hero_class is distinct from 'warrior' or str <> 9 or int <> 1 or con <> 6 or per <> 3 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'warrior', str = 9, int = 1, con = 6, per = 3, price = 0, rarity = 'epic' where id = 'weapon_special_winter2016Warrior' and (hero_class is distinct from 'warrior' or str <> 9 or int <> 1 or con <> 6 or per <> 3 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'warrior', str = 10, int = 1, con = 6, per = 3, price = 0, rarity = 'epic' where id = 'weapon_special_spring2016Warrior' and (hero_class is distinct from 'warrior' or str <> 10 or int <> 1 or con <> 6 or per <> 3 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'warrior', str = 10, int = 1, con = 6, per = 3, price = 0, rarity = 'epic' where id = 'weapon_special_summer2016Warrior' and (hero_class is distinct from 'warrior' or str <> 10 or int <> 1 or con <> 6 or per <> 3 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'warrior', str = 10, int = 1, con = 6, per = 3, price = 0, rarity = 'epic' where id = 'weapon_special_fall2016Warrior' and (hero_class is distinct from 'warrior' or str <> 10 or int <> 1 or con <> 6 or per <> 3 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'warrior', str = 10, int = 1, con = 6, per = 3, price = 0, rarity = 'epic' where id = 'weapon_special_winter2017Warrior' and (hero_class is distinct from 'warrior' or str <> 10 or int <> 1 or con <> 6 or per <> 3 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'warrior', str = 10, int = 1, con = 6, per = 3, price = 0, rarity = 'epic' where id = 'weapon_special_spring2017Warrior' and (hero_class is distinct from 'warrior' or str <> 10 or int <> 1 or con <> 6 or per <> 3 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'warrior', str = 10, int = 1, con = 6, per = 3, price = 0, rarity = 'epic' where id = 'weapon_special_summer2017Warrior' and (hero_class is distinct from 'warrior' or str <> 10 or int <> 1 or con <> 6 or per <> 3 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'warrior', str = 10, int = 1, con = 6, per = 3, price = 0, rarity = 'epic' where id = 'weapon_special_fall2017Warrior' and (hero_class is distinct from 'warrior' or str <> 10 or int <> 1 or con <> 6 or per <> 3 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'warrior', str = 11, int = 1, con = 6, per = 3, price = 0, rarity = 'epic' where id = 'weapon_special_winter2018Warrior' and (hero_class is distinct from 'warrior' or str <> 11 or int <> 1 or con <> 6 or per <> 3 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'wizard', str = 1, int = 14, con = 4, per = 9, price = 0, rarity = 'epic' where id = 'weapon_special_winter2018Mage' and (hero_class is distinct from 'wizard' or str <> 1 or int <> 14 or con <> 4 or per <> 9 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'warrior', str = 11, int = 1, con = 6, per = 3, price = 0, rarity = 'epic' where id = 'weapon_special_spring2018Warrior' and (hero_class is distinct from 'warrior' or str <> 11 or int <> 1 or con <> 6 or per <> 3 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'wizard', str = 1, int = 14, con = 4, per = 9, price = 0, rarity = 'epic' where id = 'weapon_special_spring2018Mage' and (hero_class is distinct from 'wizard' or str <> 1 or int <> 14 or con <> 4 or per <> 9 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'warrior', str = 11, int = 1, con = 6, per = 3, price = 0, rarity = 'epic' where id = 'weapon_special_summer2018Warrior' and (hero_class is distinct from 'warrior' or str <> 11 or int <> 1 or con <> 6 or per <> 3 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'wizard', str = 1, int = 14, con = 4, per = 9, price = 0, rarity = 'epic' where id = 'weapon_special_summer2018Mage' and (hero_class is distinct from 'wizard' or str <> 1 or int <> 14 or con <> 4 or per <> 9 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'warrior', str = 11, int = 1, con = 6, per = 3, price = 0, rarity = 'epic' where id = 'weapon_special_fall2018Warrior' and (hero_class is distinct from 'warrior' or str <> 11 or int <> 1 or con <> 6 or per <> 3 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'wizard', str = 1, int = 15, con = 4, per = 9, price = 0, rarity = 'epic' where id = 'weapon_special_fall2018Mage' and (hero_class is distinct from 'wizard' or str <> 1 or int <> 15 or con <> 4 or per <> 9 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'warrior', str = 11, int = 1, con = 6, per = 3, price = 0, rarity = 'epic' where id = 'weapon_special_winter2019Warrior' and (hero_class is distinct from 'warrior' or str <> 11 or int <> 1 or con <> 6 or per <> 3 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'wizard', str = 1, int = 15, con = 4, per = 9, price = 0, rarity = 'epic' where id = 'weapon_special_winter2019Mage' and (hero_class is distinct from 'wizard' or str <> 1 or int <> 15 or con <> 4 or per <> 9 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'warrior', str = 11, int = 1, con = 6, per = 3, price = 0, rarity = 'epic' where id = 'weapon_special_spring2019Warrior' and (hero_class is distinct from 'warrior' or str <> 11 or int <> 1 or con <> 6 or per <> 3 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'wizard', str = 1, int = 15, con = 4, per = 9, price = 0, rarity = 'epic' where id = 'weapon_special_spring2019Mage' and (hero_class is distinct from 'wizard' or str <> 1 or int <> 15 or con <> 4 or per <> 9 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'warrior', str = 11, int = 1, con = 7, per = 3, price = 0, rarity = 'epic' where id = 'weapon_special_summer2019Warrior' and (hero_class is distinct from 'warrior' or str <> 11 or int <> 1 or con <> 7 or per <> 3 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'warrior', str = 11, int = 1, con = 7, per = 3, price = 0, rarity = 'epic' where id = 'weapon_special_fall2019Warrior' and (hero_class is distinct from 'warrior' or str <> 11 or int <> 1 or con <> 7 or per <> 3 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'wizard', str = 1, int = 15, con = 4, per = 9, price = 0, rarity = 'epic' where id = 'weapon_special_fall2019Mage' and (hero_class is distinct from 'wizard' or str <> 1 or int <> 15 or con <> 4 or per <> 9 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 22, int = 0, con = 0, per = 0, price = 0, rarity = 'epic' where id = 'weapon_special_ks2019' and (hero_class is distinct from 'cosmetic' or str <> 22 or int <> 0 or con <> 0 or per <> 0 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'warrior', str = 11, int = 1, con = 7, per = 3, price = 0, rarity = 'epic' where id = 'weapon_special_winter2020Warrior' and (hero_class is distinct from 'warrior' or str <> 11 or int <> 1 or con <> 7 or per <> 3 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'wizard', str = 1, int = 15, con = 4, per = 9, price = 0, rarity = 'epic' where id = 'weapon_special_winter2020Mage' and (hero_class is distinct from 'wizard' or str <> 1 or int <> 15 or con <> 4 or per <> 9 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'warrior', str = 11, int = 1, con = 7, per = 3, price = 0, rarity = 'epic' where id = 'weapon_special_spring2020Warrior' and (hero_class is distinct from 'warrior' or str <> 11 or int <> 1 or con <> 7 or per <> 3 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'wizard', str = 2, int = 15, con = 4, per = 9, price = 0, rarity = 'epic' where id = 'weapon_special_spring2020Mage' and (hero_class is distinct from 'wizard' or str <> 2 or int <> 15 or con <> 4 or per <> 9 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'warrior', str = 11, int = 1, con = 7, per = 3, price = 0, rarity = 'epic' where id = 'weapon_special_summer2020Warrior' and (hero_class is distinct from 'warrior' or str <> 11 or int <> 1 or con <> 7 or per <> 3 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'wizard', str = 2, int = 15, con = 4, per = 9, price = 0, rarity = 'epic' where id = 'weapon_special_summer2020Mage' and (hero_class is distinct from 'wizard' or str <> 2 or int <> 15 or con <> 4 or per <> 9 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'warrior', str = 11, int = 1, con = 7, per = 3, price = 0, rarity = 'epic' where id = 'weapon_special_fall2020Warrior' and (hero_class is distinct from 'warrior' or str <> 11 or int <> 1 or con <> 7 or per <> 3 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'wizard', str = 2, int = 15, con = 4, per = 9, price = 0, rarity = 'epic' where id = 'weapon_special_fall2020Mage' and (hero_class is distinct from 'wizard' or str <> 2 or int <> 15 or con <> 4 or per <> 9 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'warrior', str = 11, int = 1, con = 7, per = 3, price = 0, rarity = 'epic' where id = 'weapon_special_winter2021Warrior' and (hero_class is distinct from 'warrior' or str <> 11 or int <> 1 or con <> 7 or per <> 3 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'wizard', str = 2, int = 15, con = 4, per = 9, price = 0, rarity = 'epic' where id = 'weapon_special_winter2021Mage' and (hero_class is distinct from 'wizard' or str <> 2 or int <> 15 or con <> 4 or per <> 9 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'warrior', str = 12, int = 1, con = 7, per = 3, price = 0, rarity = 'epic' where id = 'weapon_special_spring2021Warrior' and (hero_class is distinct from 'warrior' or str <> 12 or int <> 1 or con <> 7 or per <> 3 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'wizard', str = 2, int = 15, con = 4, per = 9, price = 0, rarity = 'epic' where id = 'weapon_special_spring2021Mage' and (hero_class is distinct from 'wizard' or str <> 2 or int <> 15 or con <> 4 or per <> 9 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'warrior', str = 12, int = 1, con = 7, per = 3, price = 0, rarity = 'epic' where id = 'weapon_special_summer2021Warrior' and (hero_class is distinct from 'warrior' or str <> 12 or int <> 1 or con <> 7 or per <> 3 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'wizard', str = 2, int = 16, con = 5, per = 9, price = 0, rarity = 'epic' where id = 'weapon_special_summer2021Mage' and (hero_class is distinct from 'wizard' or str <> 2 or int <> 16 or con <> 5 or per <> 9 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'warrior', str = 12, int = 1, con = 7, per = 3, price = 0, rarity = 'epic' where id = 'weapon_special_fall2021Warrior' and (hero_class is distinct from 'warrior' or str <> 12 or int <> 1 or con <> 7 or per <> 3 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'wizard', str = 2, int = 16, con = 5, per = 9, price = 0, rarity = 'epic' where id = 'weapon_special_fall2021Mage' and (hero_class is distinct from 'wizard' or str <> 2 or int <> 16 or con <> 5 or per <> 9 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'warrior', str = 12, int = 1, con = 7, per = 3, price = 0, rarity = 'epic' where id = 'weapon_special_winter2022Warrior' and (hero_class is distinct from 'warrior' or str <> 12 or int <> 1 or con <> 7 or per <> 3 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'wizard', str = 2, int = 16, con = 5, per = 9, price = 0, rarity = 'epic' where id = 'weapon_special_winter2022Mage' and (hero_class is distinct from 'wizard' or str <> 2 or int <> 16 or con <> 5 or per <> 9 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'warrior', str = 12, int = 1, con = 7, per = 3, price = 0, rarity = 'epic' where id = 'weapon_special_spring2022Warrior' and (hero_class is distinct from 'warrior' or str <> 12 or int <> 1 or con <> 7 or per <> 3 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'wizard', str = 2, int = 16, con = 5, per = 9, price = 0, rarity = 'epic' where id = 'weapon_special_spring2022Mage' and (hero_class is distinct from 'wizard' or str <> 2 or int <> 16 or con <> 5 or per <> 9 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'warrior', str = 12, int = 1, con = 7, per = 3, price = 0, rarity = 'epic' where id = 'weapon_special_summer2022Warrior' and (hero_class is distinct from 'warrior' or str <> 12 or int <> 1 or con <> 7 or per <> 3 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'wizard', str = 2, int = 16, con = 5, per = 9, price = 0, rarity = 'epic' where id = 'weapon_special_summer2022Mage' and (hero_class is distinct from 'wizard' or str <> 2 or int <> 16 or con <> 5 or per <> 9 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'warrior', str = 12, int = 1, con = 7, per = 3, price = 0, rarity = 'epic' where id = 'weapon_special_fall2022Warrior' and (hero_class is distinct from 'warrior' or str <> 12 or int <> 1 or con <> 7 or per <> 3 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'wizard', str = 2, int = 16, con = 5, per = 10, price = 0, rarity = 'epic' where id = 'weapon_special_fall2022Mage' and (hero_class is distinct from 'wizard' or str <> 2 or int <> 16 or con <> 5 or per <> 10 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'warrior', str = 12, int = 1, con = 7, per = 4, price = 0, rarity = 'epic' where id = 'weapon_special_winter2023Warrior' and (hero_class is distinct from 'warrior' or str <> 12 or int <> 1 or con <> 7 or per <> 4 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'wizard', str = 2, int = 16, con = 5, per = 10, price = 0, rarity = 'epic' where id = 'weapon_special_winter2023Mage' and (hero_class is distinct from 'wizard' or str <> 2 or int <> 16 or con <> 5 or per <> 10 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'warrior', str = 12, int = 1, con = 7, per = 4, price = 0, rarity = 'epic' where id = 'weapon_special_spring2023Warrior' and (hero_class is distinct from 'warrior' or str <> 12 or int <> 1 or con <> 7 or per <> 4 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'wizard', str = 2, int = 16, con = 5, per = 10, price = 0, rarity = 'epic' where id = 'weapon_special_spring2023Mage' and (hero_class is distinct from 'wizard' or str <> 2 or int <> 16 or con <> 5 or per <> 10 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'warrior', str = 12, int = 1, con = 7, per = 4, price = 0, rarity = 'epic' where id = 'weapon_special_summer2023Warrior' and (hero_class is distinct from 'warrior' or str <> 12 or int <> 1 or con <> 7 or per <> 4 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'wizard', str = 2, int = 16, con = 5, per = 10, price = 0, rarity = 'epic' where id = 'weapon_special_summer2023Mage' and (hero_class is distinct from 'wizard' or str <> 2 or int <> 16 or con <> 5 or per <> 10 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'warrior', str = 13, int = 1, con = 7, per = 4, price = 0, rarity = 'legendary' where id = 'weapon_special_fall2023Warrior' and (hero_class is distinct from 'warrior' or str <> 13 or int <> 1 or con <> 7 or per <> 4 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'wizard', str = 2, int = 16, con = 5, per = 10, price = 0, rarity = 'epic' where id = 'weapon_special_fall2023Mage' and (hero_class is distinct from 'wizard' or str <> 2 or int <> 16 or con <> 5 or per <> 10 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'warrior', str = 13, int = 1, con = 7, per = 4, price = 0, rarity = 'legendary' where id = 'weapon_special_winter2024Warrior' and (hero_class is distinct from 'warrior' or str <> 13 or int <> 1 or con <> 7 or per <> 4 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'wizard', str = 2, int = 18, con = 5, per = 10, price = 0, rarity = 'epic' where id = 'weapon_special_winter2024Mage' and (hero_class is distinct from 'wizard' or str <> 2 or int <> 18 or con <> 5 or per <> 10 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'warrior', str = 13, int = 1, con = 8, per = 4, price = 0, rarity = 'legendary' where id = 'weapon_special_spring2024Warrior' and (hero_class is distinct from 'warrior' or str <> 13 or int <> 1 or con <> 8 or per <> 4 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'wizard', str = 2, int = 18, con = 5, per = 10, price = 0, rarity = 'epic' where id = 'weapon_special_spring2024Mage' and (hero_class is distinct from 'wizard' or str <> 2 or int <> 18 or con <> 5 or per <> 10 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'warrior', str = 13, int = 1, con = 8, per = 4, price = 0, rarity = 'legendary' where id = 'weapon_special_summer2024Warrior' and (hero_class is distinct from 'warrior' or str <> 13 or int <> 1 or con <> 8 or per <> 4 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'wizard', str = 2, int = 18, con = 5, per = 10, price = 0, rarity = 'epic' where id = 'weapon_special_summer2024Mage' and (hero_class is distinct from 'wizard' or str <> 2 or int <> 18 or con <> 5 or per <> 10 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'warrior', str = 14, int = 1, con = 8, per = 4, price = 0, rarity = 'legendary' where id = 'weapon_special_fall2024Warrior' and (hero_class is distinct from 'warrior' or str <> 14 or int <> 1 or con <> 8 or per <> 4 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'wizard', str = 2, int = 18, con = 5, per = 11, price = 0, rarity = 'legendary' where id = 'weapon_special_fall2024Mage' and (hero_class is distinct from 'wizard' or str <> 2 or int <> 18 or con <> 5 or per <> 11 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'warrior', str = 14, int = 1, con = 8, per = 4, price = 0, rarity = 'legendary' where id = 'weapon_special_winter2025Warrior' and (hero_class is distinct from 'warrior' or str <> 14 or int <> 1 or con <> 8 or per <> 4 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'wizard', str = 2, int = 19, con = 6, per = 11, price = 0, rarity = 'legendary' where id = 'weapon_special_winter2025Mage' and (hero_class is distinct from 'wizard' or str <> 2 or int <> 19 or con <> 6 or per <> 11 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'warrior', str = 14, int = 1, con = 8, per = 4, price = 0, rarity = 'legendary' where id = 'weapon_special_spring2025Warrior' and (hero_class is distinct from 'warrior' or str <> 14 or int <> 1 or con <> 8 or per <> 4 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'wizard', str = 2, int = 19, con = 6, per = 11, price = 0, rarity = 'legendary' where id = 'weapon_special_spring2025Mage' and (hero_class is distinct from 'wizard' or str <> 2 or int <> 19 or con <> 6 or per <> 11 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'warrior', str = 14, int = 1, con = 9, per = 4, price = 0, rarity = 'legendary' where id = 'weapon_special_summer2025Warrior' and (hero_class is distinct from 'warrior' or str <> 14 or int <> 1 or con <> 9 or per <> 4 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'wizard', str = 2, int = 19, con = 6, per = 12, price = 0, rarity = 'legendary' where id = 'weapon_special_summer2025Mage' and (hero_class is distinct from 'wizard' or str <> 2 or int <> 19 or con <> 6 or per <> 12 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'warrior', str = 14, int = 1, con = 9, per = 4, price = 0, rarity = 'legendary' where id = 'weapon_special_fall2025Warrior' and (hero_class is distinct from 'warrior' or str <> 14 or int <> 1 or con <> 9 or per <> 4 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'wizard', str = 2, int = 19, con = 6, per = 12, price = 0, rarity = 'legendary' where id = 'weapon_special_fall2025Mage' and (hero_class is distinct from 'wizard' or str <> 2 or int <> 19 or con <> 6 or per <> 12 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'warrior', str = 14, int = 1, con = 9, per = 4, price = 0, rarity = 'legendary' where id = 'weapon_special_winter2026Warrior' and (hero_class is distinct from 'warrior' or str <> 14 or int <> 1 or con <> 9 or per <> 4 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'wizard', str = 2, int = 21, con = 6, per = 12, price = 0, rarity = 'legendary' where id = 'weapon_special_winter2026Mage' and (hero_class is distinct from 'wizard' or str <> 2 or int <> 21 or con <> 6 or per <> 12 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'warrior', str = 15, int = 1, con = 9, per = 4, price = 0, rarity = 'legendary' where id = 'weapon_special_spring2026Warrior' and (hero_class is distinct from 'warrior' or str <> 15 or int <> 1 or con <> 9 or per <> 4 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'wizard', str = 2, int = 21, con = 6, per = 12, price = 0, rarity = 'legendary' where id = 'weapon_special_spring2026Mage' and (hero_class is distinct from 'wizard' or str <> 2 or int <> 21 or con <> 6 or per <> 12 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'warrior', str = 15, int = 1, con = 9, per = 4, price = 0, rarity = 'legendary' where id = 'weapon_special_summer2026Warrior' and (hero_class is distinct from 'warrior' or str <> 15 or int <> 1 or con <> 9 or per <> 4 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'wizard', str = 2, int = 21, con = 6, per = 13, price = 0, rarity = 'legendary' where id = 'weapon_special_summer2026Mage' and (hero_class is distinct from 'wizard' or str <> 2 or int <> 21 or con <> 6 or per <> 13 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'warrior', str = 15, int = 1, con = 9, per = 4, price = 0, rarity = 'legendary' where id = 'weapon_special_fall2026Warrior' and (hero_class is distinct from 'warrior' or str <> 15 or int <> 1 or con <> 9 or per <> 4 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'wizard', str = 2, int = 21, con = 6, per = 13, price = 0, rarity = 'legendary' where id = 'weapon_special_fall2026Mage' and (hero_class is distinct from 'wizard' or str <> 2 or int <> 21 or con <> 6 or per <> 13 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'warrior', str = 15, int = 2, con = 9, per = 4, price = 0, rarity = 'legendary' where id = 'weapon_special_winter2027Warrior' and (hero_class is distinct from 'warrior' or str <> 15 or int <> 2 or con <> 9 or per <> 4 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'wizard', str = 2, int = 22, con = 7, per = 13, price = 0, rarity = 'legendary' where id = 'weapon_special_winter2027Mage' and (hero_class is distinct from 'wizard' or str <> 2 or int <> 22 or con <> 7 or per <> 13 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 5, int = 0, con = 5, per = 5, price = 104, rarity = 'rare' where id = 'weapon_armoire_basicCrossbow' and (hero_class is distinct from 'cosmetic' or str <> 5 or int <> 0 or con <> 5 or per <> 5 or price <> 104 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 4, int = 4, con = 4, per = 4, price = 108, rarity = 'rare' where id = 'weapon_armoire_goldWingStaff' and (hero_class is distinct from 'cosmetic' or str <> 4 or int <> 4 or con <> 4 or per <> 4 or price <> 108 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 7, int = 0, con = 7, per = 8, price = 131, rarity = 'rare' where id = 'weapon_armoire_blueLongbow' and (hero_class is distinct from 'cosmetic' or str <> 7 or int <> 0 or con <> 7 or per <> 8 or price <> 131 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 15, int = 0, con = 0, per = 0, price = 104, rarity = 'rare' where id = 'weapon_armoire_glowingSpear' and (hero_class is distinct from 'cosmetic' or str <> 15 or int <> 0 or con <> 0 or per <> 0 or price <> 104 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 8, con = 0, per = 8, price = 108, rarity = 'rare' where id = 'weapon_armoire_jesterBaton' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 8 or con <> 0 or per <> 8 or price <> 108 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 0, con = 0, per = 15, price = 104, rarity = 'rare' where id = 'weapon_armoire_miningPickax' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 0 or con <> 0 or per <> 15 or price <> 104 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 15, int = 0, con = 0, per = 0, price = 104, rarity = 'rare' where id = 'weapon_armoire_cannon' and (hero_class is distinct from 'cosmetic' or str <> 15 or int <> 0 or con <> 0 or per <> 0 or price <> 104 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 15, int = 0, con = 0, per = 0, price = 104, rarity = 'rare' where id = 'weapon_armoire_ogreClub' and (hero_class is distinct from 'cosmetic' or str <> 15 or int <> 0 or con <> 0 or per <> 0 or price <> 104 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 8, con = 0, per = 9, price = 108, rarity = 'rare' where id = 'weapon_armoire_forestFungusStaff' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 8 or con <> 0 or per <> 9 or price <> 108 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 6, int = 6, con = 6, per = 0, price = 113, rarity = 'rare' where id = 'weapon_armoire_hoofClippers' and (hero_class is distinct from 'cosmetic' or str <> 6 or int <> 6 or con <> 6 or per <> 0 or price <> 113 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 9, int = 0, con = 0, per = 8, price = 108, rarity = 'rare' where id = 'weapon_armoire_weaversComb' and (hero_class is distinct from 'cosmetic' or str <> 9 or int <> 0 or con <> 0 or per <> 8 or price <> 108 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 5, int = 5, con = 5, per = 0, price = 104, rarity = 'rare' where id = 'weapon_armoire_flutteryArmy' and (hero_class is distinct from 'cosmetic' or str <> 5 or int <> 5 or con <> 5 or per <> 0 or price <> 104 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 6, con = 6, per = 6, price = 113, rarity = 'rare' where id = 'weapon_armoire_bambooCane' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 6 or con <> 6 or per <> 6 or price <> 113 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 15, int = 0, con = 0, per = 0, price = 104, rarity = 'rare' where id = 'weapon_armoire_livelyMatch' and (hero_class is distinct from 'cosmetic' or str <> 15 or int <> 0 or con <> 0 or per <> 0 or price <> 104 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 13, int = 0, con = 12, per = 0, price = 0, rarity = 'legendary' where id = 'weapon_armoire_funnyFoolBaton' and (hero_class is distinct from 'cosmetic' or str <> 13 or int <> 0 or con <> 12 or per <> 0 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'healer', str = 5, int = 9, con = 15, per = 1, price = 0, rarity = 'legendary' where id = 'armor_healer_5' and (hero_class is distinct from 'healer' or str <> 5 or int <> 9 or con <> 15 or per <> 1 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'rogue', str = 9, int = 2, con = 4, per = 15, price = 0, rarity = 'legendary' where id = 'armor_rogue_5' and (hero_class is distinct from 'rogue' or str <> 9 or int <> 2 or con <> 4 or per <> 15 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 0, con = 22, per = 0, price = 0, rarity = 'epic' where id = 'armor_special_0' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 0 or con <> 22 or per <> 0 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 6, int = 6, con = 5, per = 5, price = 0, rarity = 'epic' where id = 'armor_special_1' and (hero_class is distinct from 'cosmetic' or str <> 6 or int <> 6 or con <> 5 or per <> 5 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 13, con = 12, per = 0, price = 0, rarity = 'legendary' where id = 'armor_special_2' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 13 or con <> 12 or per <> 0 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 6, int = 6, con = 5, per = 5, price = 0, rarity = 'epic' where id = 'armor_special_takeThis' and (hero_class is distinct from 'cosmetic' or str <> 6 or int <> 6 or con <> 5 or per <> 5 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 7, int = 6, con = 6, per = 6, price = 0, rarity = 'legendary' where id = 'armor_special_heroicTunic' and (hero_class is distinct from 'cosmetic' or str <> 7 or int <> 6 or con <> 6 or per <> 6 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 0, con = 16, per = 0, price = 108, rarity = 'rare' where id = 'armor_special_pageArmor' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 0 or con <> 16 or per <> 0 or price <> 108 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 16, con = 0, per = 0, price = 108, rarity = 'rare' where id = 'armor_special_sneakthiefRobes' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 16 or con <> 0 or per <> 0 or price <> 108 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 0, con = 0, per = 17, price = 108, rarity = 'rare' where id = 'armor_special_snowSovereignRobes' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 0 or con <> 0 or per <> 17 or price <> 108 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 0, con = 0, per = 17, price = 108, rarity = 'rare' where id = 'armor_special_dandySuit' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 0 or con <> 0 or per <> 17 or price <> 108 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 0, con = 17, per = 0, price = 108, rarity = 'rare' where id = 'armor_special_nomadsCuirass' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 0 or con <> 17 or per <> 0 or price <> 108 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 0, con = 0, per = 17, price = 108, rarity = 'rare' where id = 'armor_special_samuraiArmor' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 0 or con <> 0 or per <> 17 or price <> 108 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'rogue', str = 6, int = 1, con = 3, per = 9, price = 0, rarity = 'epic' where id = 'armor_special_spring2015Rogue' and (hero_class is distinct from 'rogue' or str <> 6 or int <> 1 or con <> 3 or per <> 9 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'healer', str = 3, int = 6, con = 9, per = 1, price = 0, rarity = 'epic' where id = 'armor_special_spring2015Healer' and (hero_class is distinct from 'healer' or str <> 3 or int <> 6 or con <> 9 or per <> 1 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'rogue', str = 6, int = 1, con = 3, per = 9, price = 0, rarity = 'epic' where id = 'armor_special_summer2015Rogue' and (hero_class is distinct from 'rogue' or str <> 6 or int <> 1 or con <> 3 or per <> 9 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'healer', str = 3, int = 6, con = 9, per = 1, price = 0, rarity = 'epic' where id = 'armor_special_summer2015Healer' and (hero_class is distinct from 'healer' or str <> 3 or int <> 6 or con <> 9 or per <> 1 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'rogue', str = 6, int = 1, con = 3, per = 9, price = 0, rarity = 'epic' where id = 'armor_special_fall2015Rogue' and (hero_class is distinct from 'rogue' or str <> 6 or int <> 1 or con <> 3 or per <> 9 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'healer', str = 3, int = 6, con = 9, per = 1, price = 0, rarity = 'epic' where id = 'armor_special_fall2015Healer' and (hero_class is distinct from 'healer' or str <> 3 or int <> 6 or con <> 9 or per <> 1 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'rogue', str = 6, int = 1, con = 3, per = 10, price = 0, rarity = 'epic' where id = 'armor_special_winter2016Rogue' and (hero_class is distinct from 'rogue' or str <> 6 or int <> 1 or con <> 3 or per <> 10 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'healer', str = 3, int = 6, con = 9, per = 1, price = 0, rarity = 'epic' where id = 'armor_special_winter2016Healer' and (hero_class is distinct from 'healer' or str <> 3 or int <> 6 or con <> 9 or per <> 1 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'rogue', str = 6, int = 1, con = 3, per = 10, price = 0, rarity = 'epic' where id = 'armor_special_spring2016Rogue' and (hero_class is distinct from 'rogue' or str <> 6 or int <> 1 or con <> 3 or per <> 10 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'healer', str = 3, int = 6, con = 10, per = 1, price = 0, rarity = 'epic' where id = 'armor_special_spring2016Healer' and (hero_class is distinct from 'healer' or str <> 3 or int <> 6 or con <> 10 or per <> 1 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'rogue', str = 6, int = 1, con = 3, per = 10, price = 0, rarity = 'epic' where id = 'armor_special_summer2016Rogue' and (hero_class is distinct from 'rogue' or str <> 6 or int <> 1 or con <> 3 or per <> 10 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'healer', str = 3, int = 6, con = 10, per = 1, price = 0, rarity = 'epic' where id = 'armor_special_summer2016Healer' and (hero_class is distinct from 'healer' or str <> 3 or int <> 6 or con <> 10 or per <> 1 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'rogue', str = 6, int = 1, con = 3, per = 10, price = 0, rarity = 'epic' where id = 'armor_special_fall2016Rogue' and (hero_class is distinct from 'rogue' or str <> 6 or int <> 1 or con <> 3 or per <> 10 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'healer', str = 3, int = 6, con = 10, per = 1, price = 0, rarity = 'epic' where id = 'armor_special_fall2016Healer' and (hero_class is distinct from 'healer' or str <> 3 or int <> 6 or con <> 10 or per <> 1 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'rogue', str = 6, int = 1, con = 3, per = 10, price = 0, rarity = 'epic' where id = 'armor_special_winter2017Rogue' and (hero_class is distinct from 'rogue' or str <> 6 or int <> 1 or con <> 3 or per <> 10 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'healer', str = 3, int = 6, con = 10, per = 1, price = 0, rarity = 'epic' where id = 'armor_special_winter2017Healer' and (hero_class is distinct from 'healer' or str <> 3 or int <> 6 or con <> 10 or per <> 1 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'rogue', str = 6, int = 1, con = 3, per = 10, price = 0, rarity = 'epic' where id = 'armor_special_spring2017Rogue' and (hero_class is distinct from 'rogue' or str <> 6 or int <> 1 or con <> 3 or per <> 10 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'healer', str = 3, int = 6, con = 10, per = 1, price = 0, rarity = 'epic' where id = 'armor_special_spring2017Healer' and (hero_class is distinct from 'healer' or str <> 3 or int <> 6 or con <> 10 or per <> 1 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'rogue', str = 6, int = 1, con = 3, per = 10, price = 0, rarity = 'epic' where id = 'armor_special_summer2017Rogue' and (hero_class is distinct from 'rogue' or str <> 6 or int <> 1 or con <> 3 or per <> 10 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'healer', str = 3, int = 6, con = 10, per = 1, price = 0, rarity = 'epic' where id = 'armor_special_summer2017Healer' and (hero_class is distinct from 'healer' or str <> 3 or int <> 6 or con <> 10 or per <> 1 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'rogue', str = 6, int = 1, con = 3, per = 11, price = 0, rarity = 'epic' where id = 'armor_special_fall2017Rogue' and (hero_class is distinct from 'rogue' or str <> 6 or int <> 1 or con <> 3 or per <> 11 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'healer', str = 3, int = 6, con = 10, per = 1, price = 0, rarity = 'epic' where id = 'armor_special_fall2017Healer' and (hero_class is distinct from 'healer' or str <> 3 or int <> 6 or con <> 10 or per <> 1 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'rogue', str = 6, int = 1, con = 3, per = 11, price = 0, rarity = 'epic' where id = 'armor_special_winter2018Rogue' and (hero_class is distinct from 'rogue' or str <> 6 or int <> 1 or con <> 3 or per <> 11 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'healer', str = 3, int = 6, con = 11, per = 1, price = 0, rarity = 'epic' where id = 'armor_special_winter2018Healer' and (hero_class is distinct from 'healer' or str <> 3 or int <> 6 or con <> 11 or per <> 1 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'rogue', str = 6, int = 1, con = 3, per = 11, price = 0, rarity = 'epic' where id = 'armor_special_spring2018Rogue' and (hero_class is distinct from 'rogue' or str <> 6 or int <> 1 or con <> 3 or per <> 11 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'healer', str = 3, int = 6, con = 11, per = 1, price = 0, rarity = 'epic' where id = 'armor_special_spring2018Healer' and (hero_class is distinct from 'healer' or str <> 3 or int <> 6 or con <> 11 or per <> 1 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'rogue', str = 6, int = 1, con = 3, per = 11, price = 0, rarity = 'epic' where id = 'armor_special_summer2018Rogue' and (hero_class is distinct from 'rogue' or str <> 6 or int <> 1 or con <> 3 or per <> 11 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'healer', str = 3, int = 6, con = 11, per = 1, price = 0, rarity = 'epic' where id = 'armor_special_summer2018Healer' and (hero_class is distinct from 'healer' or str <> 3 or int <> 6 or con <> 11 or per <> 1 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'rogue', str = 6, int = 1, con = 3, per = 11, price = 0, rarity = 'epic' where id = 'armor_special_fall2018Rogue' and (hero_class is distinct from 'rogue' or str <> 6 or int <> 1 or con <> 3 or per <> 11 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'healer', str = 3, int = 6, con = 11, per = 1, price = 0, rarity = 'epic' where id = 'armor_special_fall2018Healer' and (hero_class is distinct from 'healer' or str <> 3 or int <> 6 or con <> 11 or per <> 1 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'rogue', str = 6, int = 1, con = 3, per = 11, price = 0, rarity = 'epic' where id = 'armor_special_winter2019Rogue' and (hero_class is distinct from 'rogue' or str <> 6 or int <> 1 or con <> 3 or per <> 11 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'healer', str = 3, int = 6, con = 11, per = 1, price = 0, rarity = 'epic' where id = 'armor_special_winter2019Healer' and (hero_class is distinct from 'healer' or str <> 3 or int <> 6 or con <> 11 or per <> 1 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'rogue', str = 6, int = 1, con = 3, per = 11, price = 0, rarity = 'epic' where id = 'armor_special_spring2019Rogue' and (hero_class is distinct from 'rogue' or str <> 6 or int <> 1 or con <> 3 or per <> 11 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'healer', str = 3, int = 6, con = 11, per = 1, price = 0, rarity = 'epic' where id = 'armor_special_spring2019Healer' and (hero_class is distinct from 'healer' or str <> 3 or int <> 6 or con <> 11 or per <> 1 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'rogue', str = 7, int = 1, con = 3, per = 11, price = 0, rarity = 'epic' where id = 'armor_special_summer2019Rogue' and (hero_class is distinct from 'rogue' or str <> 7 or int <> 1 or con <> 3 or per <> 11 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'healer', str = 3, int = 7, con = 11, per = 1, price = 0, rarity = 'epic' where id = 'armor_special_summer2019Healer' and (hero_class is distinct from 'healer' or str <> 3 or int <> 7 or con <> 11 or per <> 1 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'rogue', str = 7, int = 1, con = 3, per = 11, price = 0, rarity = 'epic' where id = 'armor_special_fall2019Rogue' and (hero_class is distinct from 'rogue' or str <> 7 or int <> 1 or con <> 3 or per <> 11 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'healer', str = 3, int = 7, con = 11, per = 1, price = 0, rarity = 'epic' where id = 'armor_special_fall2019Healer' and (hero_class is distinct from 'healer' or str <> 3 or int <> 7 or con <> 11 or per <> 1 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 0, con = 22, per = 0, price = 0, rarity = 'epic' where id = 'armor_special_ks2019' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 0 or con <> 22 or per <> 0 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'rogue', str = 7, int = 1, con = 3, per = 11, price = 0, rarity = 'epic' where id = 'armor_special_winter2020Rogue' and (hero_class is distinct from 'rogue' or str <> 7 or int <> 1 or con <> 3 or per <> 11 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'healer', str = 3, int = 7, con = 11, per = 1, price = 0, rarity = 'epic' where id = 'armor_special_winter2020Healer' and (hero_class is distinct from 'healer' or str <> 3 or int <> 7 or con <> 11 or per <> 1 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'rogue', str = 7, int = 1, con = 3, per = 11, price = 0, rarity = 'epic' where id = 'armor_special_spring2020Rogue' and (hero_class is distinct from 'rogue' or str <> 7 or int <> 1 or con <> 3 or per <> 11 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'healer', str = 3, int = 7, con = 11, per = 1, price = 0, rarity = 'epic' where id = 'armor_special_spring2020Healer' and (hero_class is distinct from 'healer' or str <> 3 or int <> 7 or con <> 11 or per <> 1 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'rogue', str = 7, int = 1, con = 3, per = 11, price = 0, rarity = 'epic' where id = 'armor_special_summer2020Rogue' and (hero_class is distinct from 'rogue' or str <> 7 or int <> 1 or con <> 3 or per <> 11 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'healer', str = 3, int = 7, con = 11, per = 1, price = 0, rarity = 'epic' where id = 'armor_special_summer2020Healer' and (hero_class is distinct from 'healer' or str <> 3 or int <> 7 or con <> 11 or per <> 1 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'rogue', str = 7, int = 1, con = 3, per = 11, price = 0, rarity = 'epic' where id = 'armor_special_fall2020Rogue' and (hero_class is distinct from 'rogue' or str <> 7 or int <> 1 or con <> 3 or per <> 11 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'healer', str = 3, int = 7, con = 11, per = 1, price = 0, rarity = 'epic' where id = 'armor_special_fall2020Healer' and (hero_class is distinct from 'healer' or str <> 3 or int <> 7 or con <> 11 or per <> 1 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'rogue', str = 7, int = 1, con = 3, per = 11, price = 0, rarity = 'epic' where id = 'armor_special_winter2021Rogue' and (hero_class is distinct from 'rogue' or str <> 7 or int <> 1 or con <> 3 or per <> 11 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'healer', str = 3, int = 7, con = 11, per = 1, price = 0, rarity = 'epic' where id = 'armor_special_winter2021Healer' and (hero_class is distinct from 'healer' or str <> 3 or int <> 7 or con <> 11 or per <> 1 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'rogue', str = 7, int = 1, con = 3, per = 12, price = 0, rarity = 'epic' where id = 'armor_special_spring2021Rogue' and (hero_class is distinct from 'rogue' or str <> 7 or int <> 1 or con <> 3 or per <> 12 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'healer', str = 3, int = 7, con = 12, per = 1, price = 0, rarity = 'epic' where id = 'armor_special_spring2021Healer' and (hero_class is distinct from 'healer' or str <> 3 or int <> 7 or con <> 12 or per <> 1 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'rogue', str = 7, int = 1, con = 3, per = 12, price = 0, rarity = 'epic' where id = 'armor_special_summer2021Rogue' and (hero_class is distinct from 'rogue' or str <> 7 or int <> 1 or con <> 3 or per <> 12 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'healer', str = 3, int = 7, con = 12, per = 1, price = 0, rarity = 'epic' where id = 'armor_special_summer2021Healer' and (hero_class is distinct from 'healer' or str <> 3 or int <> 7 or con <> 12 or per <> 1 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'rogue', str = 7, int = 1, con = 3, per = 12, price = 0, rarity = 'epic' where id = 'armor_special_fall2021Rogue' and (hero_class is distinct from 'rogue' or str <> 7 or int <> 1 or con <> 3 or per <> 12 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'healer', str = 3, int = 7, con = 12, per = 1, price = 0, rarity = 'epic' where id = 'armor_special_fall2021Healer' and (hero_class is distinct from 'healer' or str <> 3 or int <> 7 or con <> 12 or per <> 1 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'rogue', str = 7, int = 1, con = 3, per = 12, price = 0, rarity = 'epic' where id = 'armor_special_winter2022Rogue' and (hero_class is distinct from 'rogue' or str <> 7 or int <> 1 or con <> 3 or per <> 12 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'healer', str = 3, int = 7, con = 12, per = 1, price = 0, rarity = 'epic' where id = 'armor_special_winter2022Healer' and (hero_class is distinct from 'healer' or str <> 3 or int <> 7 or con <> 12 or per <> 1 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'rogue', str = 7, int = 1, con = 3, per = 12, price = 0, rarity = 'epic' where id = 'armor_special_spring2022Rogue' and (hero_class is distinct from 'rogue' or str <> 7 or int <> 1 or con <> 3 or per <> 12 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'healer', str = 3, int = 7, con = 12, per = 1, price = 0, rarity = 'epic' where id = 'armor_special_spring2022Healer' and (hero_class is distinct from 'healer' or str <> 3 or int <> 7 or con <> 12 or per <> 1 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'rogue', str = 7, int = 1, con = 3, per = 12, price = 0, rarity = 'epic' where id = 'armor_special_summer2022Rogue' and (hero_class is distinct from 'rogue' or str <> 7 or int <> 1 or con <> 3 or per <> 12 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'healer', str = 3, int = 7, con = 12, per = 1, price = 0, rarity = 'epic' where id = 'armor_special_summer2022Healer' and (hero_class is distinct from 'healer' or str <> 3 or int <> 7 or con <> 12 or per <> 1 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'rogue', str = 7, int = 1, con = 3, per = 12, price = 0, rarity = 'epic' where id = 'armor_special_fall2022Rogue' and (hero_class is distinct from 'rogue' or str <> 7 or int <> 1 or con <> 3 or per <> 12 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'healer', str = 3, int = 7, con = 12, per = 1, price = 0, rarity = 'epic' where id = 'armor_special_fall2022Healer' and (hero_class is distinct from 'healer' or str <> 3 or int <> 7 or con <> 12 or per <> 1 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'rogue', str = 7, int = 1, con = 4, per = 12, price = 0, rarity = 'epic' where id = 'armor_special_winter2023Rogue' and (hero_class is distinct from 'rogue' or str <> 7 or int <> 1 or con <> 4 or per <> 12 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'healer', str = 4, int = 7, con = 12, per = 1, price = 0, rarity = 'epic' where id = 'armor_special_winter2023Healer' and (hero_class is distinct from 'healer' or str <> 4 or int <> 7 or con <> 12 or per <> 1 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'rogue', str = 7, int = 1, con = 4, per = 12, price = 0, rarity = 'epic' where id = 'armor_special_spring2023Rogue' and (hero_class is distinct from 'rogue' or str <> 7 or int <> 1 or con <> 4 or per <> 12 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'healer', str = 4, int = 7, con = 12, per = 1, price = 0, rarity = 'epic' where id = 'armor_special_spring2023Healer' and (hero_class is distinct from 'healer' or str <> 4 or int <> 7 or con <> 12 or per <> 1 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'rogue', str = 7, int = 1, con = 4, per = 12, price = 0, rarity = 'epic' where id = 'armor_special_summer2023Rogue' and (hero_class is distinct from 'rogue' or str <> 7 or int <> 1 or con <> 4 or per <> 12 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'healer', str = 4, int = 7, con = 12, per = 1, price = 0, rarity = 'epic' where id = 'armor_special_summer2023Healer' and (hero_class is distinct from 'healer' or str <> 4 or int <> 7 or con <> 12 or per <> 1 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'healer', str = 4, int = 8, con = 12, per = 1, price = 0, rarity = 'legendary' where id = 'armor_special_fall2023Healer' and (hero_class is distinct from 'healer' or str <> 4 or int <> 8 or con <> 12 or per <> 1 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'rogue', str = 8, int = 1, con = 4, per = 12, price = 0, rarity = 'legendary' where id = 'armor_special_fall2023Rogue' and (hero_class is distinct from 'rogue' or str <> 8 or int <> 1 or con <> 4 or per <> 12 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'healer', str = 4, int = 8, con = 12, per = 1, price = 0, rarity = 'legendary' where id = 'armor_special_winter2024Healer' and (hero_class is distinct from 'healer' or str <> 4 or int <> 8 or con <> 12 or per <> 1 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'rogue', str = 8, int = 1, con = 4, per = 13, price = 0, rarity = 'legendary' where id = 'armor_special_winter2024Rogue' and (hero_class is distinct from 'rogue' or str <> 8 or int <> 1 or con <> 4 or per <> 13 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'healer', str = 4, int = 8, con = 13, per = 1, price = 0, rarity = 'legendary' where id = 'armor_special_spring2024Healer' and (hero_class is distinct from 'healer' or str <> 4 or int <> 8 or con <> 13 or per <> 1 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'rogue', str = 8, int = 1, con = 4, per = 13, price = 0, rarity = 'legendary' where id = 'armor_special_spring2024Rogue' and (hero_class is distinct from 'rogue' or str <> 8 or int <> 1 or con <> 4 or per <> 13 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'healer', str = 4, int = 8, con = 13, per = 1, price = 0, rarity = 'legendary' where id = 'armor_special_summer2024Healer' and (hero_class is distinct from 'healer' or str <> 4 or int <> 8 or con <> 13 or per <> 1 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'rogue', str = 8, int = 1, con = 4, per = 13, price = 0, rarity = 'legendary' where id = 'armor_special_summer2024Rogue' and (hero_class is distinct from 'rogue' or str <> 8 or int <> 1 or con <> 4 or per <> 13 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'healer', str = 4, int = 8, con = 14, per = 1, price = 0, rarity = 'legendary' where id = 'armor_special_fall2024Healer' and (hero_class is distinct from 'healer' or str <> 4 or int <> 8 or con <> 14 or per <> 1 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'rogue', str = 8, int = 1, con = 4, per = 14, price = 0, rarity = 'legendary' where id = 'armor_special_fall2024Rogue' and (hero_class is distinct from 'rogue' or str <> 8 or int <> 1 or con <> 4 or per <> 14 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'healer', str = 4, int = 8, con = 14, per = 1, price = 0, rarity = 'legendary' where id = 'armor_special_winter2025Healer' and (hero_class is distinct from 'healer' or str <> 4 or int <> 8 or con <> 14 or per <> 1 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'rogue', str = 8, int = 1, con = 4, per = 14, price = 0, rarity = 'legendary' where id = 'armor_special_winter2025Rogue' and (hero_class is distinct from 'rogue' or str <> 8 or int <> 1 or con <> 4 or per <> 14 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'rogue', str = 8, int = 1, con = 4, per = 14, price = 0, rarity = 'legendary' where id = 'armor_special_spring2025Rogue' and (hero_class is distinct from 'rogue' or str <> 8 or int <> 1 or con <> 4 or per <> 14 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'healer', str = 4, int = 8, con = 14, per = 1, price = 0, rarity = 'legendary' where id = 'armor_special_spring2025Healer' and (hero_class is distinct from 'healer' or str <> 4 or int <> 8 or con <> 14 or per <> 1 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'rogue', str = 9, int = 1, con = 4, per = 14, price = 0, rarity = 'legendary' where id = 'armor_special_summer2025Rogue' and (hero_class is distinct from 'rogue' or str <> 9 or int <> 1 or con <> 4 or per <> 14 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'healer', str = 4, int = 9, con = 14, per = 1, price = 0, rarity = 'legendary' where id = 'armor_special_summer2025Healer' and (hero_class is distinct from 'healer' or str <> 4 or int <> 9 or con <> 14 or per <> 1 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'healer', str = 4, int = 9, con = 14, per = 1, price = 0, rarity = 'legendary' where id = 'armor_special_fall2025Healer' and (hero_class is distinct from 'healer' or str <> 4 or int <> 9 or con <> 14 or per <> 1 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'rogue', str = 9, int = 1, con = 4, per = 14, price = 0, rarity = 'legendary' where id = 'armor_special_fall2025Rogue' and (hero_class is distinct from 'rogue' or str <> 9 or int <> 1 or con <> 4 or per <> 14 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'healer', str = 4, int = 9, con = 14, per = 1, price = 0, rarity = 'legendary' where id = 'armor_special_winter2026Healer' and (hero_class is distinct from 'healer' or str <> 4 or int <> 9 or con <> 14 or per <> 1 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'rogue', str = 9, int = 1, con = 4, per = 14, price = 0, rarity = 'legendary' where id = 'armor_special_winter2026Rogue' and (hero_class is distinct from 'rogue' or str <> 9 or int <> 1 or con <> 4 or per <> 14 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'rogue', str = 9, int = 1, con = 4, per = 15, price = 0, rarity = 'legendary' where id = 'armor_special_spring2026Rogue' and (hero_class is distinct from 'rogue' or str <> 9 or int <> 1 or con <> 4 or per <> 15 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'healer', str = 4, int = 9, con = 15, per = 1, price = 0, rarity = 'legendary' where id = 'armor_special_spring2026Healer' and (hero_class is distinct from 'healer' or str <> 4 or int <> 9 or con <> 15 or per <> 1 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'rogue', str = 9, int = 1, con = 4, per = 15, price = 0, rarity = 'legendary' where id = 'armor_special_summer2026Rogue' and (hero_class is distinct from 'rogue' or str <> 9 or int <> 1 or con <> 4 or per <> 15 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'healer', str = 4, int = 9, con = 15, per = 1, price = 0, rarity = 'legendary' where id = 'armor_special_summer2026Healer' and (hero_class is distinct from 'healer' or str <> 4 or int <> 9 or con <> 15 or per <> 1 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'rogue', str = 9, int = 1, con = 4, per = 15, price = 0, rarity = 'legendary' where id = 'armor_special_fall2026Rogue' and (hero_class is distinct from 'rogue' or str <> 9 or int <> 1 or con <> 4 or per <> 15 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'healer', str = 4, int = 9, con = 15, per = 1, price = 0, rarity = 'legendary' where id = 'armor_special_fall2026Healer' and (hero_class is distinct from 'healer' or str <> 4 or int <> 9 or con <> 15 or per <> 1 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'rogue', str = 9, int = 2, con = 4, per = 15, price = 0, rarity = 'legendary' where id = 'armor_special_winter2027Rogue' and (hero_class is distinct from 'rogue' or str <> 9 or int <> 2 or con <> 4 or per <> 15 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'healer', str = 5, int = 9, con = 15, per = 1, price = 0, rarity = 'legendary' where id = 'armor_special_winter2027Healer' and (hero_class is distinct from 'healer' or str <> 5 or int <> 9 or con <> 15 or per <> 1 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 5, int = 5, con = 0, per = 5, price = 104, rarity = 'rare' where id = 'armor_armoire_rancherRobes' and (hero_class is distinct from 'cosmetic' or str <> 5 or int <> 5 or con <> 0 or per <> 5 or price <> 104 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 8, int = 0, con = 8, per = 0, price = 108, rarity = 'rare' where id = 'armor_armoire_goldenToga' and (hero_class is distinct from 'cosmetic' or str <> 8 or int <> 0 or con <> 8 or per <> 0 or price <> 108 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 0, con = 9, per = 7, price = 108, rarity = 'rare' where id = 'armor_armoire_hornedIronArmor' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 0 or con <> 9 or per <> 7 or price <> 108 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 5, int = 6, con = 6, per = 0, price = 108, rarity = 'rare' where id = 'armor_armoire_plagueDoctorOvercoat' and (hero_class is distinct from 'cosmetic' or str <> 5 or int <> 6 or con <> 6 or per <> 0 or price <> 108 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 9, int = 0, con = 0, per = 9, price = 113, rarity = 'rare' where id = 'armor_armoire_shepherdRobes' and (hero_class is distinct from 'cosmetic' or str <> 9 or int <> 0 or con <> 0 or per <> 9 or price <> 113 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 5, con = 5, per = 5, price = 104, rarity = 'rare' where id = 'armor_armoire_royalRobes' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 5 or con <> 5 or per <> 5 or price <> 104 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 0, con = 15, per = 0, price = 104, rarity = 'rare' where id = 'armor_armoire_dragonTamerArmor' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 0 or con <> 15 or per <> 0 or price <> 104 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 15, con = 0, per = 0, price = 104, rarity = 'rare' where id = 'armor_armoire_jesterCostume' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 15 or con <> 0 or per <> 0 or price <> 104 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 0, con = 15, per = 0, price = 104, rarity = 'rare' where id = 'armor_armoire_cannoneerRags' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 0 or con <> 15 or per <> 0 or price <> 104 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 0, con = 0, per = 15, price = 104, rarity = 'rare' where id = 'armor_armoire_vermilionArcherArmor' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 0 or con <> 0 or per <> 15 or price <> 104 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 0, con = 15, per = 0, price = 104, rarity = 'rare' where id = 'armor_armoire_ogreArmor' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 0 or con <> 15 or per <> 0 or price <> 104 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 8, int = 7, con = 7, per = 0, price = 0, rarity = 'epic' where id = 'armor_armoire_redPartyDress' and (hero_class is distinct from 'cosmetic' or str <> 8 or int <> 7 or con <> 7 or per <> 0 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 7, int = 0, con = 9, per = 0, price = 108, rarity = 'rare' where id = 'armor_armoire_ramFleeceRobes' and (hero_class is distinct from 'cosmetic' or str <> 7 or int <> 0 or con <> 9 or per <> 0 or price <> 108 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 0, con = 7, per = 8, price = 104, rarity = 'rare' where id = 'armor_armoire_mushroomDruidArmor' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 0 or con <> 7 or per <> 8 or price <> 104 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 0, con = 8, per = 8, price = 108, rarity = 'rare' where id = 'armor_armoire_greenFestivalYukata' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 0 or con <> 8 or per <> 8 or price <> 108 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 8, int = 8, con = 0, per = 0, price = 108, rarity = 'rare' where id = 'armor_armoire_swanDancerTutu' and (hero_class is distinct from 'cosmetic' or str <> 8 or int <> 8 or con <> 0 or per <> 0 or price <> 108 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 8, int = 7, con = 0, per = 7, price = 0, rarity = 'epic' where id = 'armor_armoire_yellowPartyDress' and (hero_class is distinct from 'cosmetic' or str <> 8 or int <> 7 or con <> 0 or per <> 7 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 15, int = 0, con = 0, per = 0, price = 104, rarity = 'rare' where id = 'armor_armoire_antiProcrastinationArmor' and (hero_class is distinct from 'cosmetic' or str <> 15 or int <> 0 or con <> 0 or per <> 0 or price <> 104 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 6, con = 6, per = 6, price = 113, rarity = 'rare' where id = 'armor_armoire_farrierOutfit' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 6 or con <> 6 or per <> 6 or price <> 113 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 9, con = 8, per = 0, price = 108, rarity = 'rare' where id = 'armor_armoire_wovenRobes' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 9 or con <> 8 or per <> 0 or price <> 108 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 5, int = 0, con = 5, per = 5, price = 104, rarity = 'rare' where id = 'armor_armoire_flutteryFrock' and (hero_class is distinct from 'cosmetic' or str <> 5 or int <> 0 or con <> 5 or per <> 5 or price <> 104 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 8, int = 0, con = 7, per = 7, price = 0, rarity = 'epic' where id = 'armor_armoire_bluePartyDress' and (hero_class is distinct from 'cosmetic' or str <> 8 or int <> 0 or con <> 7 or per <> 7 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 0, con = 15, per = 0, price = 104, rarity = 'rare' where id = 'armor_armoire_jeweledArcherArmor' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 0 or con <> 15 or per <> 0 or price <> 104 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 0, con = 10, per = 5, price = 104, rarity = 'rare' where id = 'armor_armoire_coverallsOfBookbinding' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 0 or con <> 10 or per <> 5 or price <> 104 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 10, con = 0, per = 5, price = 104, rarity = 'rare' where id = 'armor_armoire_softBlueSuit' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 10 or con <> 0 or per <> 5 or price <> 104 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 6, int = 6, con = 0, per = 6, price = 113, rarity = 'rare' where id = 'armor_armoire_boatingJacket' and (hero_class is distinct from 'cosmetic' or str <> 6 or int <> 6 or con <> 0 or per <> 6 or price <> 113 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 0, con = 8, per = 8, price = 108, rarity = 'rare' where id = 'armor_armoire_astronomersRobe' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 0 or con <> 8 or per <> 8 or price <> 108 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 8, int = 7, con = 7, per = 0, price = 0, rarity = 'epic' where id = 'armor_armoire_matchMakersApron' and (hero_class is distinct from 'cosmetic' or str <> 8 or int <> 7 or con <> 7 or per <> 0 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 11, int = 0, con = 11, per = 0, price = 0, rarity = 'epic' where id = 'armor_armoire_baseballUniform' and (hero_class is distinct from 'cosmetic' or str <> 11 or int <> 0 or con <> 11 or per <> 0 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 8, int = 8, con = 0, per = 0, price = 108, rarity = 'rare' where id = 'armor_armoire_greenFluffTrimmedCoat' and (hero_class is distinct from 'cosmetic' or str <> 8 or int <> 8 or con <> 0 or per <> 0 or price <> 108 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 0, con = 7, per = 10, price = 108, rarity = 'rare' where id = 'armor_armoire_softWhiteSuit' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 0 or con <> 7 or per <> 10 or price <> 108 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 15, int = 0, con = 0, per = 0, price = 104, rarity = 'rare' where id = 'armor_armoire_funnyFoolCostume' and (hero_class is distinct from 'cosmetic' or str <> 15 or int <> 0 or con <> 0 or per <> 0 or price <> 104 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 8, int = 0, con = 8, per = 0, price = 108, rarity = 'rare' where id = 'armor_armoire_springPetalYukata' and (hero_class is distinct from 'cosmetic' or str <> 8 or int <> 0 or con <> 8 or per <> 0 or price <> 108 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 8, int = 0, con = 8, per = 0, price = 108, rarity = 'rare' where id = 'armor_armoire_redWaistcoat' and (hero_class is distinct from 'cosmetic' or str <> 8 or int <> 0 or con <> 8 or per <> 0 or price <> 108 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 8, int = 0, con = 8, per = 0, price = 108, rarity = 'rare' where id = 'armor_armoire_softOrangeSuit' and (hero_class is distinct from 'cosmetic' or str <> 8 or int <> 0 or con <> 8 or per <> 0 or price <> 108 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 8, int = 7, con = 7, per = 0, price = 0, rarity = 'epic' where id = 'armor_armoire_blackPartyDress' and (hero_class is distinct from 'cosmetic' or str <> 8 or int <> 7 or con <> 7 or per <> 0 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 9, int = 0, con = 9, per = 0, price = 113, rarity = 'rare' where id = 'armor_armoire_softYellowSuit' and (hero_class is distinct from 'cosmetic' or str <> 9 or int <> 0 or con <> 9 or per <> 0 or price <> 113 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 22, con = 0, per = 0, price = 0, rarity = 'epic' where id = 'head_special_0' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 22 or con <> 0 or per <> 0 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 6, int = 6, con = 5, per = 5, price = 0, rarity = 'epic' where id = 'head_special_1' and (hero_class is distinct from 'cosmetic' or str <> 6 or int <> 6 or con <> 5 or per <> 5 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 13, int = 12, con = 0, per = 0, price = 0, rarity = 'legendary' where id = 'head_special_2' and (hero_class is distinct from 'cosmetic' or str <> 13 or int <> 12 or con <> 0 or per <> 0 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 6, int = 6, con = 5, per = 5, price = 0, rarity = 'epic' where id = 'head_special_takeThis' and (hero_class is distinct from 'cosmetic' or str <> 6 or int <> 6 or con <> 5 or per <> 5 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 0, con = 0, per = 16, price = 108, rarity = 'rare' where id = 'head_special_pageHelm' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 0 or con <> 0 or per <> 16 or price <> 108 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 0, con = 0, per = 16, price = 108, rarity = 'rare' where id = 'head_special_clandestineCowl' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 0 or con <> 0 or per <> 16 or price <> 108 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 0, con = 16, per = 0, price = 108, rarity = 'rare' where id = 'head_special_snowSovereignCrown' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 0 or con <> 16 or per <> 0 or price <> 108 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 16, int = 0, con = 0, per = 0, price = 108, rarity = 'rare' where id = 'head_special_spikedHelm' and (hero_class is distinct from 'cosmetic' or str <> 16 or int <> 0 or con <> 0 or per <> 0 or price <> 108 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 0, con = 17, per = 0, price = 108, rarity = 'rare' where id = 'head_special_dandyHat' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 0 or con <> 17 or per <> 0 or price <> 108 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 17, con = 0, per = 0, price = 108, rarity = 'rare' where id = 'head_special_kabuto' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 17 or con <> 0 or per <> 0 or price <> 108 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 22, con = 0, per = 0, price = 0, rarity = 'epic' where id = 'head_special_ks2019' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 22 or con <> 0 or per <> 0 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 5, int = 5, con = 5, per = 0, price = 104, rarity = 'rare' where id = 'head_armoire_redHairbow' and (hero_class is distinct from 'cosmetic' or str <> 5 or int <> 5 or con <> 5 or per <> 0 or price <> 104 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 5, con = 5, per = 5, price = 104, rarity = 'rare' where id = 'head_armoire_violetFloppyHat' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 5 or con <> 5 or per <> 5 or price <> 104 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 5, int = 5, con = 0, per = 5, price = 104, rarity = 'rare' where id = 'head_armoire_rancherHat' and (hero_class is distinct from 'cosmetic' or str <> 5 or int <> 5 or con <> 0 or per <> 5 or price <> 104 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 5, con = 5, per = 5, price = 104, rarity = 'rare' where id = 'head_armoire_blueHairbow' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 5 or con <> 5 or per <> 5 or price <> 104 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 0, con = 8, per = 8, price = 108, rarity = 'rare' where id = 'head_armoire_goldenLaurels' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 0 or con <> 8 or per <> 8 or price <> 108 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 7, int = 0, con = 9, per = 0, price = 108, rarity = 'rare' where id = 'head_armoire_hornedIronHelm' and (hero_class is distinct from 'cosmetic' or str <> 7 or int <> 0 or con <> 9 or per <> 0 or price <> 108 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 5, int = 5, con = 0, per = 5, price = 104, rarity = 'rare' where id = 'head_armoire_yellowHairbow' and (hero_class is distinct from 'cosmetic' or str <> 5 or int <> 5 or con <> 0 or per <> 5 or price <> 104 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 6, con = 6, per = 6, price = 113, rarity = 'rare' where id = 'head_armoire_redFloppyHat' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 6 or con <> 6 or per <> 6 or price <> 113 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 6, int = 5, con = 5, per = 0, price = 108, rarity = 'rare' where id = 'head_armoire_plagueDoctorHat' and (hero_class is distinct from 'cosmetic' or str <> 6 or int <> 5 or con <> 5 or per <> 0 or price <> 108 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 9, con = 0, per = 9, price = 113, rarity = 'rare' where id = 'head_armoire_blackCat' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 9 or con <> 0 or per <> 9 or price <> 113 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 9, int = 0, con = 9, per = 0, price = 113, rarity = 'rare' where id = 'head_armoire_orangeCat' and (hero_class is distinct from 'cosmetic' or str <> 9 or int <> 0 or con <> 9 or per <> 0 or price <> 113 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 8, con = 7, per = 7, price = 0, rarity = 'epic' where id = 'head_armoire_blueFloppyHat' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 8 or con <> 7 or per <> 7 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 15, con = 0, per = 0, price = 104, rarity = 'rare' where id = 'head_armoire_dragonTamerHelm' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 15 or con <> 0 or per <> 0 or price <> 104 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 0, con = 0, per = 15, price = 104, rarity = 'rare' where id = 'head_armoire_jesterCap' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 0 or con <> 0 or per <> 15 or price <> 104 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 8, con = 7, per = 7, price = 0, rarity = 'epic' where id = 'head_armoire_greenFloppyHat' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 8 or con <> 7 or per <> 7 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 13, con = 0, per = 12, price = 0, rarity = 'legendary' where id = 'head_armoire_cannoneerBandanna' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 13 or con <> 0 or per <> 12 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 0, con = 9, per = 7, price = 108, rarity = 'rare' where id = 'head_armoire_ramHeaddress' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 0 or con <> 9 or per <> 7 or price <> 108 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 0, con = 0, per = 15, price = 104, rarity = 'rare' where id = 'head_armoire_antiProcrastinationHelm' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 0 or con <> 0 or per <> 15 or price <> 104 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 5, int = 5, con = 0, per = 5, price = 104, rarity = 'rare' where id = 'head_armoire_flutteryWig' and (hero_class is distinct from 'cosmetic' or str <> 5 or int <> 5 or con <> 0 or per <> 5 or price <> 104 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 8, con = 0, per = 8, price = 108, rarity = 'rare' where id = 'head_armoire_piraticalPrincessHeaddress' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 8 or con <> 0 or per <> 8 or price <> 108 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 15, con = 0, per = 0, price = 104, rarity = 'rare' where id = 'head_armoire_jeweledArcherHelm' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 15 or con <> 0 or per <> 0 or price <> 104 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 6, int = 0, con = 6, per = 6, price = 113, rarity = 'rare' where id = 'head_armoire_boaterHat' and (hero_class is distinct from 'cosmetic' or str <> 6 or int <> 0 or con <> 6 or per <> 6 or price <> 113 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 0, con = 15, per = 0, price = 104, rarity = 'rare' where id = 'head_armoire_matchMakersBeret' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 0 or con <> 15 or per <> 0 or price <> 104 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 8, int = 0, con = 8, per = 0, price = 108, rarity = 'rare' where id = 'head_armoire_baseballCap' and (hero_class is distinct from 'cosmetic' or str <> 8 or int <> 0 or con <> 8 or per <> 0 or price <> 108 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 8, int = 0, con = 7, per = 7, price = 0, rarity = 'epic' where id = 'head_armoire_blackFloppyHat' and (hero_class is distinct from 'cosmetic' or str <> 8 or int <> 0 or con <> 7 or per <> 7 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 5, int = 5, con = 5, per = 0, price = 104, rarity = 'rare' where id = 'head_armoire_whiteFloppyHat' and (hero_class is distinct from 'cosmetic' or str <> 5 or int <> 5 or con <> 5 or per <> 0 or price <> 104 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 0, con = 15, per = 0, price = 104, rarity = 'rare' where id = 'head_armoire_funnyFoolCap' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 0 or con <> 15 or per <> 0 or price <> 104 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 8, con = 0, per = 8, price = 108, rarity = 'rare' where id = 'head_armoire_redNewsieHat' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 8 or con <> 0 or per <> 8 or price <> 108 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 4, int = 4, con = 4, per = 4, price = 108, rarity = 'rare' where id = 'head_armoire_floppyOrangeHat' and (hero_class is distinct from 'cosmetic' or str <> 4 or int <> 4 or con <> 4 or per <> 4 or price <> 108 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 5, int = 5, con = 5, per = 0, price = 104, rarity = 'rare' where id = 'head_armoire_blackHairbow' and (hero_class is distinct from 'cosmetic' or str <> 5 or int <> 5 or con <> 5 or per <> 0 or price <> 104 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 0, con = 0, per = 22, price = 0, rarity = 'epic' where id = 'shield_special_0' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 0 or con <> 0 or per <> 22 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 6, int = 6, con = 5, per = 5, price = 0, rarity = 'epic' where id = 'shield_special_1' and (hero_class is distinct from 'cosmetic' or str <> 6 or int <> 6 or con <> 5 or per <> 5 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 6, int = 6, con = 5, per = 5, price = 0, rarity = 'epic' where id = 'shield_special_takeThis' and (hero_class is distinct from 'cosmetic' or str <> 6 or int <> 6 or con <> 5 or per <> 5 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 0, con = 13, per = 12, price = 0, rarity = 'legendary' where id = 'shield_special_goldenknight' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 0 or con <> 13 or per <> 12 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 16, con = 0, per = 0, price = 108, rarity = 'rare' where id = 'shield_special_diamondStave' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 16 or con <> 0 or per <> 0 or price <> 108 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 16, int = 0, con = 0, per = 0, price = 108, rarity = 'rare' where id = 'shield_special_lootBag' and (hero_class is distinct from 'cosmetic' or str <> 16 or int <> 0 or con <> 0 or per <> 0 or price <> 108 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 16, con = 0, per = 0, price = 108, rarity = 'rare' where id = 'shield_special_wintryMirror' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 16 or con <> 0 or per <> 0 or price <> 108 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 0, con = 17, per = 0, price = 108, rarity = 'rare' where id = 'shield_special_wakizashi' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 0 or con <> 17 or per <> 0 or price <> 108 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'wizard', str = 0, int = 4, con = 1, per = 1, price = 35, rarity = 'common' where id = 'shield_special_piDay' and (hero_class is distinct from 'wizard' or str <> 0 or int <> 4 or con <> 1 or per <> 1 or price <> 35 or rarity is distinct from 'common');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 0, con = 0, per = 22, price = 0, rarity = 'epic' where id = 'shield_special_ks2019' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 0 or con <> 0 or per <> 22 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'wizard', str = 0, int = 6, con = 2, per = 2, price = 75, rarity = 'uncommon' where id = 'shield_mystery_201701' and (hero_class is distinct from 'wizard' or str <> 0 or int <> 6 or con <> 2 or per <> 2 or price <> 75 or rarity is distinct from 'uncommon');
update public.game_gear_catalog set hero_class = 'wizard', str = 1, int = 6, con = 1, per = 2, price = 75, rarity = 'uncommon' where id = 'shield_mystery_201708' and (hero_class is distinct from 'wizard' or str <> 1 or int <> 6 or con <> 1 or per <> 2 or price <> 75 or rarity is distinct from 'uncommon');
update public.game_gear_catalog set hero_class = 'wizard', str = 0, int = 10, con = 2, per = 3, price = 135, rarity = 'rare' where id = 'shield_mystery_201709' and (hero_class is distinct from 'wizard' or str <> 0 or int <> 10 or con <> 2 or per <> 3 or price <> 135 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'wizard', str = 0, int = 10, con = 3, per = 3, price = 145, rarity = 'rare' where id = 'shield_mystery_202209' and (hero_class is distinct from 'wizard' or str <> 0 or int <> 10 or con <> 3 or per <> 3 or price <> 145 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'wizard', str = 0, int = 13, con = 3, per = 4, price = 0, rarity = 'epic' where id = 'shield_mystery_202408' and (hero_class is distinct from 'wizard' or str <> 0 or int <> 13 or con <> 3 or per <> 4 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'wizard', str = 1, int = 15, con = 4, per = 5, price = 0, rarity = 'legendary' where id = 'shield_mystery_202409' and (hero_class is distinct from 'wizard' or str <> 1 or int <> 15 or con <> 4 or per <> 5 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'wizard', str = 0, int = 11, con = 2, per = 4, price = 155, rarity = 'rare' where id = 'shield_mystery_202501' and (hero_class is distinct from 'wizard' or str <> 0 or int <> 11 or con <> 2 or per <> 4 or price <> 155 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'wizard', str = 0, int = 6, con = 3, per = 2, price = 80, rarity = 'uncommon' where id = 'shield_mystery_202506' and (hero_class is distinct from 'wizard' or str <> 0 or int <> 6 or con <> 3 or per <> 2 or price <> 80 or rarity is distinct from 'uncommon');
update public.game_gear_catalog set hero_class = 'wizard', str = 0, int = 3, con = 2, per = 1, price = 35, rarity = 'common' where id = 'shield_mystery_202511' and (hero_class is distinct from 'wizard' or str <> 0 or int <> 3 or con <> 2 or per <> 1 or price <> 35 or rarity is distinct from 'common');
update public.game_gear_catalog set hero_class = 'wizard', str = 0, int = 7, con = 1, per = 3, price = 80, rarity = 'uncommon' where id = 'shield_mystery_202605' and (hero_class is distinct from 'wizard' or str <> 0 or int <> 7 or con <> 1 or per <> 3 or price <> 80 or rarity is distinct from 'uncommon');
update public.game_gear_catalog set hero_class = 'wizard', str = 0, int = 9, con = 4, per = 3, price = 145, rarity = 'rare' where id = 'shield_mystery_202607' and (hero_class is distinct from 'wizard' or str <> 0 or int <> 9 or con <> 4 or per <> 3 or price <> 145 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'wizard', str = 0, int = 13, con = 3, per = 5, price = 0, rarity = 'epic' where id = 'shield_mystery_202610' and (hero_class is distinct from 'wizard' or str <> 0 or int <> 13 or con <> 3 or per <> 5 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'wizard', str = 0, int = 4, con = 2, per = 0, price = 35, rarity = 'common' where id = 'shield_mystery_202612' and (hero_class is distinct from 'wizard' or str <> 0 or int <> 4 or con <> 2 or per <> 0 or price <> 35 or rarity is distinct from 'common');
update public.game_gear_catalog set hero_class = 'wizard', str = 1, int = 16, con = 3, per = 5, price = 0, rarity = 'legendary' where id = 'shield_mystery_202701' and (hero_class is distinct from 'wizard' or str <> 1 or int <> 16 or con <> 3 or per <> 5 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'wizard', str = 0, int = 3, con = 1, per = 2, price = 35, rarity = 'common' where id = 'shield_mystery_301405' and (hero_class is distinct from 'wizard' or str <> 0 or int <> 3 or con <> 1 or per <> 2 or price <> 35 or rarity is distinct from 'common');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 5, con = 5, per = 5, price = 104, rarity = 'rare' where id = 'shield_armoire_royalCane' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 5 or con <> 5 or per <> 5 or price <> 104 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 0, con = 0, per = 15, price = 104, rarity = 'rare' where id = 'shield_armoire_dragonTamerShield' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 0 or con <> 0 or per <> 15 or price <> 104 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 0, con = 0, per = 15, price = 104, rarity = 'rare' where id = 'shield_armoire_mysticLamp' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 0 or con <> 0 or per <> 15 or price <> 104 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 16, int = 0, con = 0, per = 0, price = 108, rarity = 'rare' where id = 'shield_armoire_perchingFalcon' and (hero_class is distinct from 'cosmetic' or str <> 16 or int <> 0 or con <> 0 or per <> 0 or price <> 108 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 8, int = 0, con = 9, per = 0, price = 108, rarity = 'rare' where id = 'shield_armoire_mushroomDruidShield' and (hero_class is distinct from 'cosmetic' or str <> 8 or int <> 0 or con <> 9 or per <> 0 or price <> 108 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 0, con = 15, per = 0, price = 104, rarity = 'rare' where id = 'shield_armoire_antiProcrastinationShield' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 0 or con <> 15 or per <> 0 or price <> 104 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 6, int = 0, con = 6, per = 6, price = 113, rarity = 'rare' where id = 'shield_armoire_horseshoe' and (hero_class is distinct from 'cosmetic' or str <> 6 or int <> 0 or con <> 6 or per <> 6 or price <> 113 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 8, con = 0, per = 9, price = 108, rarity = 'rare' where id = 'shield_armoire_weaversShuttle' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 8 or con <> 0 or per <> 9 or price <> 108 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 5, con = 5, per = 5, price = 104, rarity = 'rare' where id = 'shield_armoire_flutteryFan' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 5 or con <> 5 or per <> 5 or price <> 104 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 0, con = 0, per = 15, price = 104, rarity = 'rare' where id = 'shield_armoire_perfectMatch' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 0 or con <> 0 or per <> 15 or price <> 104 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 4, int = 4, con = 4, per = 4, price = 108, rarity = 'rare' where id = 'shield_armoire_happyThoughts' and (hero_class is distinct from 'cosmetic' or str <> 4 or int <> 4 or con <> 4 or per <> 4 or price <> 108 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 8, con = 0, per = 8, price = 108, rarity = 'rare' where id = 'shield_armoire_springPetalUchiwa' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 8 or con <> 0 or per <> 8 or price <> 108 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 8, con = 0, per = 8, price = 108, rarity = 'rare' where id = 'shield_armoire_softOrangePillow' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 8 or con <> 0 or per <> 8 or price <> 108 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 9, con = 0, per = 9, price = 113, rarity = 'rare' where id = 'shield_armoire_softYellowPillow' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 9 or con <> 0 or per <> 9 or price <> 113 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'warrior', str = 7, int = 0, con = 5, per = 0, price = 0, rarity = 'epic' where id = 'body_special_wondercon_red' and (hero_class is distinct from 'warrior' or str <> 7 or int <> 0 or con <> 5 or per <> 0 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'healer', str = 2, int = 3, con = 7, per = 0, price = 0, rarity = 'epic' where id = 'body_special_wondercon_gold' and (hero_class is distinct from 'healer' or str <> 2 or int <> 3 or con <> 7 or per <> 0 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'rogue', str = 4, int = 0, con = 2, per = 6, price = 0, rarity = 'epic' where id = 'body_special_wondercon_black' and (hero_class is distinct from 'rogue' or str <> 4 or int <> 0 or con <> 2 or per <> 6 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 1, int = 1, con = 1, per = 1, price = 27, rarity = 'uncommon' where id = 'body_special_takeThis' and (hero_class is distinct from 'cosmetic' or str <> 1 or int <> 1 or con <> 1 or per <> 1 or price <> 27 or rarity is distinct from 'uncommon');
update public.game_gear_catalog set hero_class = 'healer', str = 0, int = 3, con = 6, per = 0, price = 95, rarity = 'rare' where id = 'body_special_summerHealer' and (hero_class is distinct from 'healer' or str <> 0 or int <> 3 or con <> 6 or per <> 0 or price <> 95 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'wizard', str = 0, int = 6, con = 3, per = 0, price = 95, rarity = 'rare' where id = 'body_special_summerMage' and (hero_class is distinct from 'wizard' or str <> 0 or int <> 6 or con <> 3 or per <> 0 or price <> 95 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'rogue', str = 3, int = 0, con = 2, per = 4, price = 95, rarity = 'rare' where id = 'body_special_summer2015Rogue' and (hero_class is distinct from 'rogue' or str <> 3 or int <> 0 or con <> 2 or per <> 4 or price <> 95 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'warrior', str = 6, int = 0, con = 3, per = 0, price = 95, rarity = 'rare' where id = 'body_special_summer2015Warrior' and (hero_class is distinct from 'warrior' or str <> 6 or int <> 0 or con <> 3 or per <> 0 or price <> 95 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 11, int = 0, con = 11, per = 0, price = 0, rarity = 'legendary' where id = 'body_special_aetherAmulet' and (hero_class is distinct from 'cosmetic' or str <> 11 or int <> 0 or con <> 11 or per <> 0 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 7, int = 0, con = 8, per = 0, price = 0, rarity = 'legendary' where id = 'body_special_namingDay2018' and (hero_class is distinct from 'cosmetic' or str <> 7 or int <> 0 or con <> 8 or per <> 0 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 8, int = 0, con = 7, per = 0, price = 0, rarity = 'legendary' where id = 'body_special_anniversary' and (hero_class is distinct from 'cosmetic' or str <> 8 or int <> 0 or con <> 7 or per <> 0 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'wizard', str = 0, int = 7, con = 5, per = 0, price = 0, rarity = 'epic' where id = 'body_mystery_201901' and (hero_class is distinct from 'wizard' or str <> 0 or int <> 7 or con <> 5 or per <> 0 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 12, con = 0, per = 0, price = 0, rarity = 'epic' where id = 'body_armoire_lifeguardWhistle' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 12 or con <> 0 or per <> 0 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'warrior', str = 6, int = 0, con = 3, per = 0, price = 95, rarity = 'rare' where id = 'back_special_wondercon_red' and (hero_class is distinct from 'warrior' or str <> 6 or int <> 0 or con <> 3 or per <> 0 or price <> 95 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'rogue', str = 3, int = 0, con = 0, per = 6, price = 95, rarity = 'rare' where id = 'back_special_wondercon_black' and (hero_class is distinct from 'rogue' or str <> 3 or int <> 0 or con <> 0 or per <> 6 or price <> 95 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 1, int = 1, con = 1, per = 1, price = 27, rarity = 'uncommon' where id = 'back_special_takeThis' and (hero_class is distinct from 'cosmetic' or str <> 1 or int <> 1 or con <> 1 or per <> 1 or price <> 27 or rarity is distinct from 'uncommon');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 7, int = 6, con = 6, per = 6, price = 0, rarity = 'legendary' where id = 'back_special_heroicAureole' and (hero_class is distinct from 'cosmetic' or str <> 7 or int <> 6 or con <> 6 or per <> 6 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'wizard', str = 0, int = 6, con = 0, per = 3, price = 95, rarity = 'rare' where id = 'back_special_snowdriftVeil' and (hero_class is distinct from 'wizard' or str <> 0 or int <> 6 or con <> 0 or per <> 3 or price <> 95 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'healer', str = 0, int = 3, con = 6, per = 0, price = 95, rarity = 'rare' where id = 'back_mystery_201402' and (hero_class is distinct from 'healer' or str <> 0 or int <> 3 or con <> 6 or per <> 0 or price <> 95 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'warrior', str = 8, int = 0, con = 4, per = 0, price = 0, rarity = 'epic' where id = 'back_mystery_201905' and (hero_class is distinct from 'warrior' or str <> 8 or int <> 0 or con <> 4 or per <> 0 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'wizard', str = 0, int = 9, con = 2, per = 4, price = 0, rarity = 'legendary' where id = 'back_mystery_202012' and (hero_class is distinct from 'wizard' or str <> 0 or int <> 9 or con <> 2 or per <> 4 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'wizard', str = 0, int = 8, con = 0, per = 4, price = 0, rarity = 'epic' where id = 'back_mystery_202105' and (hero_class is distinct from 'wizard' or str <> 0 or int <> 8 or con <> 0 or per <> 4 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'rogue', str = 4, int = 0, con = 0, per = 8, price = 0, rarity = 'epic' where id = 'back_mystery_202305' and (hero_class is distinct from 'rogue' or str <> 4 or int <> 0 or con <> 0 or per <> 8 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'warrior', str = 9, int = 0, con = 4, per = 2, price = 0, rarity = 'legendary' where id = 'back_mystery_202405' and (hero_class is distinct from 'warrior' or str <> 9 or int <> 0 or con <> 4 or per <> 2 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'healer', str = 0, int = 4, con = 8, per = 0, price = 0, rarity = 'epic' where id = 'back_mystery_202506' and (hero_class is distinct from 'healer' or str <> 0 or int <> 4 or con <> 8 or per <> 0 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 6, con = 0, per = 6, price = 0, rarity = 'epic' where id = 'back_armoire_harpsichord' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 6 or con <> 0 or per <> 6 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 7, int = 6, con = 6, per = 6, price = 0, rarity = 'legendary' where id = 'headAccessory_special_heroicCirclet' and (hero_class is distinct from 'cosmetic' or str <> 7 or int <> 6 or con <> 6 or per <> 6 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'wizard', str = 0, int = 5, con = 4, per = 0, price = 95, rarity = 'rare' where id = 'headAccessory_mystery_201502' and (hero_class is distinct from 'wizard' or str <> 0 or int <> 5 or con <> 4 or per <> 0 or price <> 95 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'healer', str = 4, int = 0, con = 5, per = 0, price = 95, rarity = 'rare' where id = 'headAccessory_mystery_201801' and (hero_class is distinct from 'healer' or str <> 4 or int <> 0 or con <> 5 or per <> 0 or price <> 95 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'warrior', str = 6, int = 0, con = 6, per = 0, price = 0, rarity = 'epic' where id = 'headAccessory_mystery_201905' and (hero_class is distinct from 'warrior' or str <> 6 or int <> 0 or con <> 6 or per <> 0 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'rogue', str = 4, int = 0, con = 0, per = 5, price = 95, rarity = 'rare' where id = 'headAccessory_mystery_202102' and (hero_class is distinct from 'rogue' or str <> 4 or int <> 0 or con <> 0 or per <> 5 or price <> 95 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'wizard', str = 0, int = 6, con = 0, per = 6, price = 0, rarity = 'epic' where id = 'headAccessory_mystery_202105' and (hero_class is distinct from 'wizard' or str <> 0 or int <> 6 or con <> 0 or per <> 6 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'warrior', str = 5, int = 4, con = 0, per = 0, price = 95, rarity = 'rare' where id = 'headAccessory_mystery_202212' and (hero_class is distinct from 'warrior' or str <> 5 or int <> 4 or con <> 0 or per <> 0 or price <> 95 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'rogue', str = 5, int = 0, con = 0, per = 7, price = 0, rarity = 'epic' where id = 'headAccessory_mystery_202305' and (hero_class is distinct from 'rogue' or str <> 5 or int <> 0 or con <> 0 or per <> 7 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'healer', str = 0, int = 6, con = 6, per = 0, price = 0, rarity = 'epic' where id = 'headAccessory_mystery_202307' and (hero_class is distinct from 'healer' or str <> 0 or int <> 6 or con <> 6 or per <> 0 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 6, con = 3, per = 6, price = 0, rarity = 'legendary' where id = 'headAccessory_mystery_202310' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 6 or con <> 3 or per <> 6 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 6, int = 3, con = 6, per = 0, price = 0, rarity = 'legendary' where id = 'headAccessory_mystery_202405' and (hero_class is distinct from 'cosmetic' or str <> 6 or int <> 3 or con <> 6 or per <> 0 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'rogue', str = 0, int = 2, con = 0, per = 7, price = 95, rarity = 'rare' where id = 'eyewear_special_summerRogue' and (hero_class is distinct from 'rogue' or str <> 0 or int <> 2 or con <> 0 or per <> 7 or price <> 95 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'warrior', str = 5, int = 0, con = 0, per = 4, price = 95, rarity = 'rare' where id = 'eyewear_special_summerWarrior' and (hero_class is distinct from 'warrior' or str <> 5 or int <> 0 or con <> 0 or per <> 4 or price <> 95 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'rogue', str = 2, int = 0, con = 0, per = 10, price = 0, rarity = 'epic' where id = 'eyewear_special_fall2019Rogue' and (hero_class is distinct from 'rogue' or str <> 2 or int <> 0 or con <> 0 or per <> 10 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'healer', str = 0, int = 5, con = 7, per = 0, price = 0, rarity = 'epic' where id = 'eyewear_special_fall2019Healer' and (hero_class is distinct from 'healer' or str <> 0 or int <> 5 or con <> 7 or per <> 0 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 3, int = 5, con = 0, per = 7, price = 0, rarity = 'legendary' where id = 'eyewear_special_ks2019' and (hero_class is distinct from 'cosmetic' or str <> 3 or int <> 5 or con <> 0 or per <> 7 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 7, con = 2, per = 6, price = 0, rarity = 'legendary' where id = 'eyewear_special_anniversary' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 7 or con <> 2 or per <> 6 or price <> 0 or rarity is distinct from 'legendary');
update public.game_gear_catalog set hero_class = 'wizard', str = 0, int = 6, con = 0, per = 3, price = 95, rarity = 'rare' where id = 'eyewear_mystery_201701' and (hero_class is distinct from 'wizard' or str <> 0 or int <> 6 or con <> 0 or per <> 3 or price <> 95 or rarity is distinct from 'rare');
update public.game_gear_catalog set hero_class = 'wizard', str = 0, int = 8, con = 0, per = 4, price = 0, rarity = 'epic' where id = 'eyewear_mystery_202201' and (hero_class is distinct from 'wizard' or str <> 0 or int <> 8 or con <> 0 or per <> 4 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 2, int = 4, con = 0, per = 6, price = 0, rarity = 'epic' where id = 'eyewear_mystery_202406' and (hero_class is distinct from 'cosmetic' or str <> 2 or int <> 4 or con <> 0 or per <> 6 or price <> 0 or rarity is distinct from 'epic');
update public.game_gear_catalog set hero_class = 'cosmetic', str = 0, int = 5, con = 0, per = 4, price = 95, rarity = 'rare' where id = 'eyewear_mystery_301405' and (hero_class is distinct from 'cosmetic' or str <> 0 or int <> 5 or con <> 0 or per <> 4 or price <> 95 or rarity is distinct from 'rare');


update public.game_universe_cards set str = 8, int = 0, con = 0, per = 0, boss_damage_pct = 7, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'db_goku';
update public.game_universe_cards set str = 8, int = 0, con = 0, per = 0, boss_damage_pct = 7, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'db_vegeta';
update public.game_universe_cards set str = 6, int = 0, con = 0, per = 0, boss_damage_pct = 5, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'db_gohan';
update public.game_universe_cards set str = 0, int = 6, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 5, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'db_frieza';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 6, boss_damage_pct = 5, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'db_beerus';
update public.game_universe_cards set str = 0, int = 4, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 5, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'db_piccolo';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 4, boss_damage_pct = 4, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'db_trunks';
update public.game_universe_cards set str = 4, int = 0, con = 0, per = 0, boss_damage_pct = 4, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'db_broly';
update public.game_universe_cards set str = 0, int = 4, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 4, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'db_cell';
update public.game_universe_cards set str = 0, int = 0, con = 3, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 5, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'db_buu';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 3, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 3, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'db_android18';
update public.game_universe_cards set str = 0, int = 0, con = 3, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 5 where id = 'db_android17';
update public.game_universe_cards set str = 0, int = 3, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 5, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'db_whis';
update public.game_universe_cards set str = 0, int = 3, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 3, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'db_gokublack';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 2, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 3, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'db_krillin';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 2, boss_damage_pct = 0, gold_pct = 3, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'db_bulma';
update public.game_universe_cards set str = 0, int = 2, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 3, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'db_roshi';
update public.game_universe_cards set str = 2, int = 0, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 2, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'db_tien';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 2, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 2, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'db_goten';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 2, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 3, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'db_yamcha';
update public.game_universe_cards set str = 8, int = 0, con = 0, per = 0, boss_damage_pct = 7, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'nar_naruto';
update public.game_universe_cards set str = 0, int = 8, con = 0, per = 0, boss_damage_pct = 7, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'nar_madara';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 6, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 5, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'nar_sasuke';
update public.game_universe_cards set str = 0, int = 6, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 5, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'nar_itachi';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 6, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 5, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'nar_minato';
update public.game_universe_cards set str = 0, int = 4, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 4, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'nar_kakashi';
update public.game_universe_cards set str = 0, int = 4, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 5, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'nar_jiraiya';
update public.game_universe_cards set str = 0, int = 4, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 4, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'nar_pain';
update public.game_universe_cards set str = 0, int = 4, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 6, stamina_mitigation_pct = 0 where id = 'nar_obito';
update public.game_universe_cards set str = 0, int = 0, con = 3, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 5 where id = 'nar_gaara';
update public.game_universe_cards set str = 3, int = 0, con = 0, per = 0, boss_damage_pct = 3, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'nar_guy';
update public.game_universe_cards set str = 0, int = 0, con = 3, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 5, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'nar_tsunade';
update public.game_universe_cards set str = 0, int = 3, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 4, stamina_mitigation_pct = 0 where id = 'nar_orochimaru';
update public.game_universe_cards set str = 0, int = 3, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 5, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'nar_shikamaru';
update public.game_universe_cards set str = 0, int = 0, con = 2, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 3, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'nar_sakura';
update public.game_universe_cards set str = 2, int = 0, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 2, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'nar_lee';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 2, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 3, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'nar_hinata';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 2, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 2, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'nar_neji';
update public.game_universe_cards set str = 0, int = 2, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 2, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'nar_deidara';
update public.game_universe_cards set str = 2, int = 0, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 3, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'nar_bee';
update public.game_universe_cards set str = 8, int = 0, con = 0, per = 0, boss_damage_pct = 7, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'op_luffy';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 8, boss_damage_pct = 7, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'op_shanks';
update public.game_universe_cards set str = 6, int = 0, con = 0, per = 0, boss_damage_pct = 5, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'op_zoro';
update public.game_universe_cards set str = 6, int = 0, con = 0, per = 0, boss_damage_pct = 5, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'op_whitebeard';
update public.game_universe_cards set str = 6, int = 0, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 7 where id = 'op_kaido';
update public.game_universe_cards set str = 0, int = 4, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 4, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'op_law';
update public.game_universe_cards set str = 0, int = 4, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 4, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'op_ace';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 4, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 4, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'op_mihawk';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 4, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 4, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'op_sanji';
update public.game_universe_cards set str = 0, int = 3, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 4, stamina_mitigation_pct = 0 where id = 'op_robin';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 3, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 3, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'op_hancock';
update public.game_universe_cards set str = 3, int = 0, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 3, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'op_sabo';
update public.game_universe_cards set str = 0, int = 3, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 3, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'op_doflamingo';
update public.game_universe_cards set str = 0, int = 0, con = 3, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 5, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'op_jinbe';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 2, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 3, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'op_nami';
update public.game_universe_cards set str = 0, int = 0, con = 2, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 3, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'op_chopper';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 2, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 3, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'op_usopp';
update public.game_universe_cards set str = 0, int = 0, con = 2, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 3, stamina_mitigation_pct = 0 where id = 'op_franky';
update public.game_universe_cards set str = 0, int = 2, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 3, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'op_brook';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 2, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 3, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'op_buggy';
update public.game_universe_cards set str = 8, int = 0, con = 0, per = 0, boss_damage_pct = 7, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'bleach_ichigo';
update public.game_universe_cards set str = 0, int = 8, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 7, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'bleach_aizen';
update public.game_universe_cards set str = 6, int = 0, con = 0, per = 0, boss_damage_pct = 5, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'bleach_yamamoto';
update public.game_universe_cards set str = 6, int = 0, con = 0, per = 0, boss_damage_pct = 5, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'bleach_kenpachi';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 6, boss_damage_pct = 5, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'bleach_byakuya';
update public.game_universe_cards set str = 0, int = 4, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 4, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'bleach_hitsugaya';
update public.game_universe_cards set str = 0, int = 4, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 5, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'bleach_urahara';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 4, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 4, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'bleach_yoruichi';
update public.game_universe_cards set str = 0, int = 4, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 4, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'bleach_ulquiorra';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 3, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 4, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'bleach_kyoraku';
update public.game_universe_cards set str = 3, int = 0, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 3, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'bleach_grimmjow';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 3, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 3, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'bleach_gin';
update public.game_universe_cards set str = 0, int = 3, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 5, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'bleach_rukia';
update public.game_universe_cards set str = 3, int = 0, con = 0, per = 0, boss_damage_pct = 3, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'bleach_renji';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 2, boss_damage_pct = 2, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'bleach_uryu';
update public.game_universe_cards set str = 0, int = 0, con = 2, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 3, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'bleach_orihime';
update public.game_universe_cards set str = 0, int = 0, con = 2, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 3 where id = 'bleach_chad';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 2, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 3, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'bleach_rangiku';
update public.game_universe_cards set str = 2, int = 0, con = 0, per = 0, boss_damage_pct = 2, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'bleach_ikkaku';
update public.game_universe_cards set str = 0, int = 2, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 3, stamina_mitigation_pct = 0 where id = 'bleach_mayuri';
update public.game_universe_cards set str = 0, int = 8, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 7, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'jjk_gojo';
update public.game_universe_cards set str = 8, int = 0, con = 0, per = 0, boss_damage_pct = 7, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'jjk_sukuna';
update public.game_universe_cards set str = 6, int = 0, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 5, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'jjk_itadori';
update public.game_universe_cards set str = 0, int = 6, con = 0, per = 0, boss_damage_pct = 5, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'jjk_yuta';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 6, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 5, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'jjk_toji';
update public.game_universe_cards set str = 0, int = 4, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 7, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'jjk_megumi';
update public.game_universe_cards set str = 0, int = 4, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 6, stamina_mitigation_pct = 0 where id = 'jjk_geto';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 4, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 4, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'jjk_nanami';
update public.game_universe_cards set str = 4, int = 0, con = 0, per = 0, boss_damage_pct = 4, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'jjk_maki';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 3, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 3, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'jjk_nobara';
update public.game_universe_cards set str = 3, int = 0, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 5, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'jjk_todo';
update public.game_universe_cards set str = 0, int = 3, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 3, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'jjk_choso';
update public.game_universe_cards set str = 0, int = 3, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 3, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'jjk_mahito';
update public.game_universe_cards set str = 0, int = 3, con = 0, per = 0, boss_damage_pct = 3, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'jjk_jogo';
update public.game_universe_cards set str = 0, int = 2, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 3, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'jjk_inumaki';
update public.game_universe_cards set str = 0, int = 0, con = 2, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 3 where id = 'jjk_panda';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 2, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 3, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'jjk_meimei';
update public.game_universe_cards set str = 0, int = 0, con = 2, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 3, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'jjk_shoko';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 2, boss_damage_pct = 0, gold_pct = 3, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'jjk_miwa';
update public.game_universe_cards set str = 0, int = 0, con = 2, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 3 where id = 'jjk_hanami';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 8, boss_damage_pct = 7, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'aot_levi';
update public.game_universe_cards set str = 8, int = 0, con = 0, per = 0, boss_damage_pct = 7, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'aot_eren';
update public.game_universe_cards set str = 6, int = 0, con = 0, per = 0, boss_damage_pct = 5, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'aot_mikasa';
update public.game_universe_cards set str = 6, int = 0, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 8, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'aot_erwin';
update public.game_universe_cards set str = 0, int = 6, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 5, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'aot_armin';
update public.game_universe_cards set str = 0, int = 4, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 6, stamina_mitigation_pct = 0 where id = 'aot_hange';
update public.game_universe_cards set str = 0, int = 0, con = 4, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 6 where id = 'aot_reiner';
update public.game_universe_cards set str = 0, int = 4, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 4, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'aot_zeke';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 4, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 4, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'aot_annie';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 3, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 5, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'aot_jean';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 3, boss_damage_pct = 0, gold_pct = 5, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'aot_sasha';
update public.game_universe_cards set str = 0, int = 0, con = 3, per = 0, boss_damage_pct = 0, gold_pct = 5, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'aot_historia';
update public.game_universe_cards set str = 0, int = 0, con = 3, per = 0, boss_damage_pct = 3, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'aot_bertholdt';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 3, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 3, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'aot_ymir';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 2, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 3 where id = 'aot_connie';
update public.game_universe_cards set str = 0, int = 2, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 3, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'aot_pieck';
update public.game_universe_cards set str = 2, int = 0, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 2, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'aot_porco';
update public.game_universe_cards set str = 0, int = 0, con = 2, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 3, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'aot_falco';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 2, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 2, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'aot_gabi';
update public.game_universe_cards set str = 2, int = 0, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 3, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'aot_kenny';
update public.game_universe_cards set str = 8, int = 0, con = 0, per = 0, boss_damage_pct = 7, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'hxh_meruem';
update public.game_universe_cards set str = 8, int = 0, con = 0, per = 0, boss_damage_pct = 7, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'hxh_netero';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 6, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 5, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'hxh_killua';
update public.game_universe_cards set str = 6, int = 0, con = 0, per = 0, boss_damage_pct = 5, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'hxh_gon';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 6, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 5, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'hxh_hisoka';
update public.game_universe_cards set str = 0, int = 4, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 4, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'hxh_kurapika';
update public.game_universe_cards set str = 0, int = 4, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 6, stamina_mitigation_pct = 0 where id = 'hxh_chrollo';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 4, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 4, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'hxh_pitou';
update public.game_universe_cards set str = 0, int = 4, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 7, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'hxh_ging';
update public.game_universe_cards set str = 0, int = 0, con = 3, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 5, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'hxh_biscuit';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 3, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 3, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'hxh_feitan';
update public.game_universe_cards set str = 0, int = 3, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 3, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'hxh_illumi';
update public.game_universe_cards set str = 0, int = 0, con = 3, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 5, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'hxh_morel';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 3, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 3, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'hxh_kite';
update public.game_universe_cards set str = 0, int = 0, con = 2, per = 0, boss_damage_pct = 0, gold_pct = 3, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'hxh_leorio';
update public.game_universe_cards set str = 2, int = 0, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 3, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'hxh_knuckle';
update public.game_universe_cards set str = 0, int = 2, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 3, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'hxh_machi';
update public.game_universe_cards set str = 0, int = 2, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 3, stamina_mitigation_pct = 0 where id = 'hxh_shalnark';
update public.game_universe_cards set str = 2, int = 0, con = 0, per = 0, boss_damage_pct = 2, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'hxh_uvogin';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 2, boss_damage_pct = 0, gold_pct = 3, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'hxh_alluka';
update public.game_universe_cards set str = 8, int = 0, con = 0, per = 0, boss_damage_pct = 7, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'bnha_midoriya';
update public.game_universe_cards set str = 0, int = 0, con = 8, per = 0, boss_damage_pct = 7, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'bnha_allmight';
update public.game_universe_cards set str = 6, int = 0, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 5, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'bnha_bakugo';
update public.game_universe_cards set str = 0, int = 6, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 5, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'bnha_todoroki';
update public.game_universe_cards set str = 0, int = 6, con = 0, per = 0, boss_damage_pct = 5, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'bnha_shigaraki';
update public.game_universe_cards set str = 0, int = 4, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 4, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'bnha_afo';
update public.game_universe_cards set str = 4, int = 0, con = 0, per = 0, boss_damage_pct = 4, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'bnha_endeavor';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 4, boss_damage_pct = 0, gold_pct = 7, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'bnha_aizawa';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 4, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 4, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'bnha_hawks';
update public.game_universe_cards set str = 3, int = 0, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 3, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'bnha_mirko';
update public.game_universe_cards set str = 0, int = 3, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 3, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'bnha_tokoyami';
update public.game_universe_cards set str = 0, int = 3, con = 0, per = 0, boss_damage_pct = 3, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'bnha_dabi';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 3, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 4, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'bnha_toga';
update public.game_universe_cards set str = 0, int = 0, con = 3, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 5 where id = 'bnha_mirio';
update public.game_universe_cards set str = 0, int = 0, con = 2, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 3, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'bnha_uraraka';
update public.game_universe_cards set str = 0, int = 0, con = 2, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 3 where id = 'bnha_kirishima';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 2, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 3, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'bnha_iida';
update public.game_universe_cards set str = 0, int = 0, con = 2, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 3, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'bnha_tsuyu';
update public.game_universe_cards set str = 0, int = 2, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 2, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'bnha_kaminari';
update public.game_universe_cards set str = 0, int = 2, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 3, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'bnha_yaoyorozu';
update public.game_universe_cards set str = 0, int = 8, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 7, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'fri_frieren';
update public.game_universe_cards set str = 8, int = 0, con = 0, per = 0, boss_damage_pct = 7, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'fri_himmel';
update public.game_universe_cards set str = 0, int = 6, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 5, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'fri_fern';
update public.game_universe_cards set str = 0, int = 6, con = 0, per = 0, boss_damage_pct = 5, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'fri_serie';
update public.game_universe_cards set str = 0, int = 6, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 5, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'fri_flamme';
update public.game_universe_cards set str = 4, int = 0, con = 0, per = 0, boss_damage_pct = 4, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'fri_stark';
update public.game_universe_cards set str = 0, int = 0, con = 4, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 6 where id = 'fri_eisen';
update public.game_universe_cards set str = 0, int = 0, con = 4, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 7, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'fri_heiter';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 4, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 4, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'fri_ubel';
update public.game_universe_cards set str = 0, int = 3, con = 0, per = 0, boss_damage_pct = 3, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'fri_denken';
update public.game_universe_cards set str = 0, int = 3, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 3, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'fri_aura';
update public.game_universe_cards set str = 0, int = 0, con = 3, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 5, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'fri_sein';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 3, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 5 where id = 'fri_sense';
update public.game_universe_cards set str = 3, int = 0, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 5 where id = 'fri_kraft';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 2, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 3, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'fri_methode';
update public.game_universe_cards set str = 2, int = 0, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 2, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'fri_wirbel';
update public.game_universe_cards set str = 0, int = 2, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 3, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'fri_land';
update public.game_universe_cards set str = 0, int = 2, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 2, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'fri_lawine';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 2, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 3, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'fri_kanne';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 2, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 3, stamina_mitigation_pct = 0 where id = 'fri_laufen';
update public.game_universe_cards set str = 8, int = 0, con = 0, per = 0, boss_damage_pct = 7, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'bsk_guts';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 8, boss_damage_pct = 7, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'bsk_griffith';
update public.game_universe_cards set str = 0, int = 0, con = 6, per = 0, boss_damage_pct = 5, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'bsk_skull_knight';
update public.game_universe_cards set str = 6, int = 0, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 5, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'bsk_zodd';
update public.game_universe_cards set str = 0, int = 6, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 5, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'bsk_schierke';
update public.game_universe_cards set str = 4, int = 0, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 7, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'bsk_casca';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 4, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 4, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'bsk_serpico';
update public.game_universe_cards set str = 0, int = 4, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 4, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'bsk_void';
update public.game_universe_cards set str = 0, int = 4, con = 0, per = 0, boss_damage_pct = 4, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'bsk_slan';
update public.game_universe_cards set str = 0, int = 3, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 5, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'bsk_farnese';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 3, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 4, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'bsk_judeau';
update public.game_universe_cards set str = 0, int = 0, con = 3, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 5 where id = 'bsk_pippin';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 3, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 3, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'bsk_irvine';
update public.game_universe_cards set str = 3, int = 0, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 3, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'bsk_silat';
update public.game_universe_cards set str = 0, int = 0, con = 2, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 3, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'bsk_puck';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 2, boss_damage_pct = 0, gold_pct = 3, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'bsk_isidro';
update public.game_universe_cards set str = 0, int = 2, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 3, stamina_mitigation_pct = 0 where id = 'bsk_rickert';
update public.game_universe_cards set str = 0, int = 0, con = 2, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 3, stamina_mitigation_pct = 0 where id = 'bsk_godot';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 2, boss_damage_pct = 0, gold_pct = 3, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'bsk_corkus';
update public.game_universe_cards set str = 0, int = 0, con = 2, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 3 where id = 'bsk_luca';
update public.game_universe_cards set str = 8, int = 0, con = 0, per = 0, boss_damage_pct = 7, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'ft_natsu';
update public.game_universe_cards set str = 0, int = 0, con = 8, per = 0, boss_damage_pct = 7, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'ft_erza';
update public.game_universe_cards set str = 0, int = 6, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 5, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'ft_zeref';
update public.game_universe_cards set str = 6, int = 0, con = 0, per = 0, boss_damage_pct = 5, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'ft_gildarts';
update public.game_universe_cards set str = 0, int = 6, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 5, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'ft_laxus';
update public.game_universe_cards set str = 0, int = 4, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 4, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'ft_gray';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 4, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 7, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'ft_lucy';
update public.game_universe_cards set str = 0, int = 4, con = 0, per = 0, boss_damage_pct = 4, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'ft_jellal';
update public.game_universe_cards set str = 0, int = 4, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 7, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'ft_mavis';
update public.game_universe_cards set str = 0, int = 0, con = 3, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 5 where id = 'ft_gajeel';
update public.game_universe_cards set str = 3, int = 0, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 3, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'ft_mirajane';
update public.game_universe_cards set str = 0, int = 0, con = 3, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 5, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'ft_wendy';
update public.game_universe_cards set str = 0, int = 0, con = 3, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 5 where id = 'ft_makarov';
update public.game_universe_cards set str = 0, int = 3, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 4, stamina_mitigation_pct = 0 where id = 'ft_ultear';
update public.game_universe_cards set str = 0, int = 2, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 2, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'ft_juvia';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 2, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 3, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'ft_happy';
update public.game_universe_cards set str = 0, int = 2, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 3, stamina_mitigation_pct = 0 where id = 'ft_levy';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 2, boss_damage_pct = 0, gold_pct = 3, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'ft_cana';
update public.game_universe_cards set str = 2, int = 0, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 2, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'ft_sting';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 2, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 2, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'ft_loke';
update public.game_universe_cards set str = 8, int = 0, con = 0, per = 0, boss_damage_pct = 7, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'cdz_seiya';
update public.game_universe_cards set str = 0, int = 8, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 7, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'cdz_shaka';
update public.game_universe_cards set str = 0, int = 6, con = 0, per = 0, boss_damage_pct = 5, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'cdz_saga';
update public.game_universe_cards set str = 6, int = 0, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 5, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'cdz_ikki';
update public.game_universe_cards set str = 0, int = 0, con = 6, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 7 where id = 'cdz_dohko';
update public.game_universe_cards set str = 0, int = 0, con = 4, per = 0, boss_damage_pct = 4, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'cdz_shiryu';
update public.game_universe_cards set str = 0, int = 4, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 4, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'cdz_hyoga';
update public.game_universe_cards set str = 0, int = 4, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 6, stamina_mitigation_pct = 0 where id = 'cdz_mu';
update public.game_universe_cards set str = 4, int = 0, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 4, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'cdz_aiolia';
update public.game_universe_cards set str = 0, int = 0, con = 3, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 5, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'cdz_shun';
update public.game_universe_cards set str = 0, int = 3, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 5, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'cdz_saori';
update public.game_universe_cards set str = 0, int = 3, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 3, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'cdz_camus';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 3, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 3, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'cdz_milo';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 3, boss_damage_pct = 3, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'cdz_aioros';
update public.game_universe_cards set str = 0, int = 2, con = 0, per = 0, boss_damage_pct = 2, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'cdz_kanon';
update public.game_universe_cards set str = 2, int = 0, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 2, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'cdz_shura';
update public.game_universe_cards set str = 0, int = 0, con = 2, per = 0, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 3 where id = 'cdz_aldebaran';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 2, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 3, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'cdz_afrodite';
update public.game_universe_cards set str = 0, int = 2, con = 0, per = 0, boss_damage_pct = 0, gold_pct = 3, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 0, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'cdz_mascara';
update public.game_universe_cards set str = 0, int = 0, con = 0, per = 2, boss_damage_pct = 0, gold_pct = 0, skill_damage_pct = 0, crit_chance_pct = 0, drop_chance_pct = 0, assist_pct = 3, fragments_pct = 0, stamina_mitigation_pct = 0 where id = 'cdz_shaina';

-- -----------------------------------------------------------------------------
-- 2. Deck de Universos com Sinergia Temática 2/3 (+4 attr) e 3/3 (+8 attr)
-- -----------------------------------------------------------------------------
create or replace function public.internal_deck_bonuses(p_metrics jsonb)
returns jsonb
language plpgsql
stable
set search_path = public, pg_temp
as $$
declare
  v_uni jsonb := coalesce(p_metrics->'universes', '{}'::jsonb);
  v_owned jsonb := coalesce(v_uni->'ownedCards', '{}'::jsonb);
  v_deck jsonb := case when jsonb_typeof(v_uni->'equippedDeck') = 'array' then v_uni->'equippedDeck' else '[]'::jsonb end;
  v_card_id text;
  v_card record;
  v_cnt integer := 0;
  v_str integer := 0;
  v_int integer := 0;
  v_con integer := 0;
  v_per integer := 0;
  v_boss_pct numeric := 0;
  v_gold_pct numeric := 0;
  v_skill_pct numeric := 0;
  v_crit_pct numeric := 0;
  v_drop_pct numeric := 0;
  v_assist_pct numeric := 0;
  v_frag_pct numeric := 0;
  v_stam_pct numeric := 0;
  v_uni_ids text[] := ARRAY[]::text[];
  v_syn_uni text := null;
  v_syn_cnt integer := 0;
  v_syn_bonus integer := 0;
  v_syn_attr text := null;
begin
  for v_card_id in select jsonb_array_elements_text(v_deck)
  loop
    exit when v_cnt >= 3;
    v_cnt := v_cnt + 1;
    if coalesce((v_owned ->> v_card_id)::integer, 0) < 1 then
      continue;
    end if;
    select * into v_card from public.game_universe_cards where id = v_card_id;
    if found then
      v_uni_ids := array_append(v_uni_ids, v_card.universe_id);
      v_str := v_str + v_card.str;
      v_int := v_int + v_card.int;
      v_con := v_con + v_card.con;
      v_per := v_per + v_card.per;
      v_boss_pct := v_boss_pct + v_card.boss_damage_pct;
      v_gold_pct := v_gold_pct + v_card.gold_pct;
      v_skill_pct := v_skill_pct + v_card.skill_damage_pct;
      v_crit_pct := v_crit_pct + v_card.crit_chance_pct;
      v_drop_pct := v_drop_pct + v_card.drop_chance_pct;
      v_assist_pct := v_assist_pct + v_card.assist_pct;
      v_frag_pct := v_frag_pct + v_card.fragments_pct;
      v_stam_pct := v_stam_pct + v_card.stamina_mitigation_pct;
    end if;
  end loop;

  select u, count(*)::integer into v_syn_uni, v_syn_cnt
  from unnest(v_uni_ids) as u
  group by u
  having count(*) >= 2
  order by count(*) desc
  limit 1;

  if v_syn_uni is not null and v_syn_cnt >= 2 then
    v_syn_bonus := case when v_syn_cnt >= 3 then 8 else 4 end;
    v_syn_attr := case v_syn_uni
      when 'sala_do_templo_db' then 'str'
      when 'konoha_naruto' then 'str'
      when 'grand_line_one_piece' then 'str'
      when 'soul_society_bleach' then 'int'
      when 'escola_jujutsu_jjk' then 'int'
      when 'ilha_paradis_aot' then 'str'
      when 'greed_island_hxh' then 'per'
      when 'ua_high_bnha' then 'con'
      when 'aureole_frieren' then 'int'
      when 'o_eclipse_berserk' then 'str'
      when 'sede_fairy_tail_ft' then 'int'
      when 'doze_casas_cdz' then 'con'
      else 'str'
    end;
    if v_syn_attr = 'str' then v_str := v_str + v_syn_bonus;
    elsif v_syn_attr = 'int' then v_int := v_int + v_syn_bonus;
    elsif v_syn_attr = 'con' then v_con := v_con + v_syn_bonus;
    elsif v_syn_attr = 'per' then v_per := v_per + v_syn_bonus;
    end if;
  end if;

  return jsonb_build_object(
    'str', v_str, 'int', v_int, 'con', v_con, 'per', v_per,
    'bossDamagePct', v_boss_pct,
    'goldPct', v_gold_pct,
    'skillDamagePct', v_skill_pct,
    'critChancePct', v_crit_pct,
    'dropChancePct', v_drop_pct,
    'assistPct', v_assist_pct,
    'fragmentsPct', v_frag_pct,
    'staminaMitigationPct', v_stam_pct
  );
end;
$$;

revoke all on function public.internal_deck_bonuses(jsonb) from public, anon, authenticated;

-- -----------------------------------------------------------------------------
-- 3. Atributos Efetivos: Dual Affinity (+50% Prim / +30% Sec) & Forja 2M (+55%)
-- -----------------------------------------------------------------------------
create or replace function public.internal_item_effective_sum(
  p_str integer,
  p_int integer,
  p_con integer,
  p_per integer,
  p_item_class text,
  p_hero_class text,
  p_enh integer
)
returns integer
language plpgsql
stable
set search_path = public, pg_temp
as $$
declare
  v_enh integer := least(5, greatest(0, coalesce(p_enh, 0)));
  v_pct_table numeric[] := ARRAY[0, 0.08, 0.16, 0.25, 0.35, 0.45];
  v_pct numeric;
  v_power integer := coalesce(p_str, 0) + coalesce(p_int, 0) + coalesce(p_con, 0) + coalesce(p_per, 0);
  v_max_stat integer;
  v_es integer; v_ei integer; v_ec integer; v_ep integer;
  v_aff numeric;
  v_gear_families text[] := public.internal_class_gear_families(p_hero_class);
begin
  if v_enh > 0 and v_power >= 1 then
    v_pct := v_pct_table[v_enh + 1];
    v_max_stat := greatest(p_str, p_int, p_con, p_per);
    v_es := case when p_str <= 0 then 0 else p_str + greatest(case when p_str = v_max_stat then v_enh else 0 end, round((p_str * v_pct)::numeric)::integer) end;
    v_ei := case when p_int <= 0 then 0 else p_int + greatest(case when p_int = v_max_stat then v_enh else 0 end, round((p_int * v_pct)::numeric)::integer) end;
    v_ec := case when p_con <= 0 then 0 else p_con + greatest(case when p_con = v_max_stat then v_enh else 0 end, round((p_con * v_pct)::numeric)::integer) end;
    v_ep := case when p_per <= 0 then 0 else p_per + greatest(case when p_per = v_max_stat then v_enh else 0 end, round((p_per * v_pct)::numeric)::integer) end;
  else
    v_es := p_str;
    v_ei := p_int;
    v_ec := p_con;
    v_ep := p_per;
  end if;
  v_aff := case
    when array_length(v_gear_families, 1) >= 1 and p_item_class = v_gear_families[1] then 1.5::numeric
    when array_length(v_gear_families, 1) >= 2 and p_item_class = v_gear_families[2] then 1.3::numeric
    else 1.0::numeric
  end;
  return (
    round((v_es * v_aff)::numeric)::integer
    + round((v_ei * v_aff)::numeric)::integer
    + round((v_ec * v_aff)::numeric)::integer
    + round((v_ep * v_aff)::numeric)::integer
  );
end;
$$;

revoke all on function public.internal_item_effective_sum(integer, integer, integer, integer, text, text, integer) from public, anon, authenticated;

create or replace function public.internal_total_attributes(
  p_hero_class text,
  p_equipped jsonb,
  p_allocated jsonb,
  p_buffs jsonb,
  p_metrics jsonb
)
returns jsonb
language plpgsql
stable
set search_path = public, pg_temp
as $$
declare
  v_slots text[] := ARRAY['weapon','shield','armor','head','headAccessory','eyewear','body','back'];
  v_slot text;
  v_item_id text;
  v_item record;
  v_enh integer;
  v_pct numeric;
  v_pct_table numeric[] := ARRAY[0, 0.08, 0.16, 0.25, 0.35, 0.45];
  v_pct_2h_table numeric[] := ARRAY[0, 0.10, 0.20, 0.30, 0.42, 0.55];
  v_power integer;
  v_max_stat integer;
  v_es integer; v_ei integer; v_ec integer; v_ep integer;
  v_aff numeric;
  v_gear_str integer := 0;
  v_gear_int integer := 0;
  v_gear_con integer := 0;
  v_gear_per integer := 0;
  v_alloc jsonb := coalesce(p_allocated, '{"str":0,"int":0,"con":0,"per":0}'::jsonb);
  v_buf jsonb := coalesce(p_buffs, '{"str":0,"int":0,"con":0,"per":0}'::jsonb);
  v_enh_map jsonb := coalesce(p_metrics->'itemEnhancements', '{}'::jsonb);
  v_deck jsonb;
  v_gear_families text[] := public.internal_class_gear_families(p_hero_class);
begin
  foreach v_slot in array v_slots
  loop
    v_item_id := coalesce(p_equipped ->> v_slot, '');
    if v_item_id = '' then
      continue;
    end if;
    select * into v_item from public.game_gear_catalog where id = v_item_id;
    if found then
      v_enh := least(5, greatest(0, coalesce((v_enh_map ->> v_item_id)::integer, 0)));
      v_power := v_item.str + v_item.int + v_item.con + v_item.per;
      if v_enh > 0 and v_power >= 1 then
        v_pct := case when coalesce(v_item.two_handed, false) then v_pct_2h_table[v_enh + 1] else v_pct_table[v_enh + 1] end;
        v_max_stat := greatest(v_item.str, v_item.int, v_item.con, v_item.per);
        v_es := case when v_item.str <= 0 then 0 else v_item.str + greatest(case when v_item.str = v_max_stat then v_enh else 0 end, round((v_item.str * v_pct)::numeric)::integer) end;
        v_ei := case when v_item.int <= 0 then 0 else v_item.int + greatest(case when v_item.int = v_max_stat then v_enh else 0 end, round((v_item.int * v_pct)::numeric)::integer) end;
        v_ec := case when v_item.con <= 0 then 0 else v_item.con + greatest(case when v_item.con = v_max_stat then v_enh else 0 end, round((v_item.con * v_pct)::numeric)::integer) end;
        v_ep := case when v_item.per <= 0 then 0 else v_item.per + greatest(case when v_item.per = v_max_stat then v_enh else 0 end, round((v_item.per * v_pct)::numeric)::integer) end;
      else
        v_es := v_item.str;
        v_ei := v_item.int;
        v_ec := v_item.con;
        v_ep := v_item.per;
      end if;
      v_aff := case
        when array_length(v_gear_families, 1) >= 1 and v_item.hero_class = v_gear_families[1] then 1.5::numeric
        when array_length(v_gear_families, 1) >= 2 and v_item.hero_class = v_gear_families[2] then 1.3::numeric
        else 1.0::numeric
      end;
      v_gear_str := v_gear_str + round((v_es * v_aff)::numeric)::integer;
      v_gear_int := v_gear_int + round((v_ei * v_aff)::numeric)::integer;
      v_gear_con := v_gear_con + round((v_ec * v_aff)::numeric)::integer;
      v_gear_per := v_gear_per + round((v_ep * v_aff)::numeric)::integer;
    end if;
  end loop;

  v_deck := public.internal_deck_bonuses(p_metrics);

  return jsonb_build_object(
    'str', v_gear_str + coalesce((v_alloc->>'str')::integer, 0) + least(25, greatest(0, coalesce((v_buf->>'str')::integer, 0))) + coalesce((v_deck->>'str')::integer, 0),
    'int', v_gear_int + coalesce((v_alloc->>'int')::integer, 0) + least(25, greatest(0, coalesce((v_buf->>'int')::integer, 0))) + coalesce((v_deck->>'int')::integer, 0),
    'con', v_gear_con + coalesce((v_alloc->>'con')::integer, 0) + least(25, greatest(0, coalesce((v_buf->>'con')::integer, 0))) + coalesce((v_deck->>'con')::integer, 0),
    'per', v_gear_per + coalesce((v_alloc->>'per')::integer, 0) + least(25, greatest(0, coalesce((v_buf->>'per')::integer, 0))) + coalesce((v_deck->>'per')::integer, 0),
    'deck', v_deck
  );
end;
$$;

revoke all on function public.internal_total_attributes(text, jsonb, jsonb, jsonb, jsonb) from public, anon, authenticated;

-- -----------------------------------------------------------------------------
-- 4. Crítico Hiperbólico & Conversão de Overcap (+1%/1%, teto +25% em Boss)
-- -----------------------------------------------------------------------------
create or replace function public.internal_raw_crit_chance(
  p_hero_class text,
  p_str integer,
  p_per integer,
  p_shadow integer,
  p_deck_crit_pct numeric
)
returns numeric
language plpgsql
stable
set search_path = public, pg_temp
as $$
declare
  v_weighted numeric := greatest(0, coalesce(p_str, 0))::numeric * 0.24 + greatest(0, coalesce(p_per, 0))::numeric * 0.32;
  v_attr_crit numeric := (v_weighted / (v_weighted + 50.0)) * 0.42;
  v_family text := coalesce((select family from public.game_classes where id = p_hero_class), p_hero_class);
  v_rogue_bonus numeric := case when v_family = 'rogue' then 0.05 else 0.0 end;
  v_shadow_bonus numeric := case when coalesce(p_shadow, 0) > 0 then (case when p_hero_class = 'assassin' then 0.25 else 0.20 end) else 0.0 end;
  v_deck_crit numeric := greatest(0, coalesce(p_deck_crit_pct, 0.0)) / 100.0;
begin
  return 0.08 + v_attr_crit + v_rogue_bonus + v_shadow_bonus + v_deck_crit;
end;
$$;

revoke all on function public.internal_raw_crit_chance(text, integer, integer, integer, numeric) from public, anon, authenticated;

create or replace function public.internal_crit_chance(
  p_hero_class text,
  p_str integer,
  p_per integer,
  p_shadow integer,
  p_deck_crit_pct numeric
)
returns numeric
language sql
stable
set search_path = public, pg_temp
as $$
  select least(0.60::numeric, public.internal_raw_crit_chance(p_hero_class, p_str, p_per, p_shadow, p_deck_crit_pct));
$$;

revoke all on function public.internal_crit_chance(text, integer, integer, integer, numeric) from public, anon, authenticated;

create or replace function public.internal_crit_overcap_bonus(
  p_hero_class text,
  p_str integer,
  p_per integer,
  p_shadow integer,
  p_deck_crit_pct numeric
)
returns numeric
language sql
stable
set search_path = public, pg_temp
as $$
  select least(0.25::numeric, greatest(0.0::numeric, public.internal_raw_crit_chance(p_hero_class, p_str, p_per, p_shadow, p_deck_crit_pct) - 0.60::numeric));
$$;

revoke all on function public.internal_crit_overcap_bonus(text, integer, integer, integer, numeric) from public, anon, authenticated;

-- -----------------------------------------------------------------------------
-- 5. Armoire 40 GP (stats > 0) & Baú Cosmético 20 GP (stats = 0)
-- -----------------------------------------------------------------------------
create or replace function public.internal_roll_gear(p_inventory jsonb, p_weights jsonb)
returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_inv jsonb := case when jsonb_typeof(p_inventory) = 'array' then p_inventory else '[]'::jsonb end;
  v_rarities text[] := ARRAY['common','uncommon','rare','epic','legendary'];
  v_def_weights numeric[] := ARRAY[48, 28, 15, 7, 2];
  v_avail text[] := ARRAY[]::text[];
  v_weights numeric[] := ARRAY[]::numeric[];
  v_total_w numeric := 0;
  v_w numeric;
  v_r text;
  v_cnt integer;
  v_i integer;
  v_roll numeric;
  v_chosen text;
  v_item record;
begin
  for v_i in 1..5
  loop
    v_r := v_rarities[v_i];
    v_w := coalesce((p_weights ->> v_r)::numeric, 0);
    if v_w > 0 then
      select count(*) into v_cnt
      from public.game_gear_catalog
      where rarity = v_r and (str + int + con + per) > 0 and not (v_inv ? id);
      if v_cnt > 0 then
        v_avail := array_append(v_avail, v_r);
        v_weights := array_append(v_weights, v_w);
        v_total_w := v_total_w + v_w;
      end if;
    end if;
  end loop;

  if array_length(v_avail, 1) is null then
    for v_i in 1..5
    loop
      v_r := v_rarities[v_i];
      select count(*) into v_cnt
      from public.game_gear_catalog
      where rarity = v_r and (str + int + con + per) > 0 and not (v_inv ? id);
      if v_cnt > 0 then
        v_avail := array_append(v_avail, v_r);
        v_weights := array_append(v_weights, v_def_weights[v_i]);
        v_total_w := v_total_w + v_def_weights[v_i];
      end if;
    end loop;
  end if;

  if array_length(v_avail, 1) is null or v_total_w <= 0 then
    return null;
  end if;

  v_roll := random() * v_total_w;
  v_chosen := v_avail[1];
  for v_i in 1..array_length(v_avail, 1)
  loop
    v_roll := v_roll - v_weights[v_i];
    if v_roll <= 0 then
      v_chosen := v_avail[v_i];
      exit;
    end if;
  end loop;

  select id, name, rarity into v_item
  from public.game_gear_catalog
  where rarity = v_chosen and (str + int + con + per) > 0 and not (v_inv ? id)
  order by random()
  limit 1;

  if not found then
    return null;
  end if;

  return jsonb_build_object(
    'id', v_item.id,
    'name', v_item.name,
    'rarity', v_item.rarity,
    'label', '[' || public.internal_rarity_label_pt(v_item.rarity) || '] ' || v_item.name
  );
end;
$$;

revoke all on function public.internal_roll_gear(jsonb, jsonb) from public, anon, authenticated;

create or replace function public.internal_roll_armoire(p_inventory jsonb)
returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_inv jsonb := case when jsonb_typeof(p_inventory) = 'array' then p_inventory else '[]'::jsonb end;
  v_has_unowned boolean;
  v_gear jsonb;
begin
  select exists (
    select 1 from public.game_gear_catalog
    where (str + int + con + per) > 0 and not (v_inv ? id)
  ) into v_has_unowned;
  if v_has_unowned and random() < 0.75 then
    v_gear := public.internal_roll_gear(v_inv, '{"common":48,"uncommon":28,"rare":15,"epic":7,"legendary":2}'::jsonb);
    if v_gear is not null then
      return jsonb_build_object(
        'kind', 'equipment',
        'item', v_gear,
        'label', v_gear->>'label'
      );
    end if;
  end if;
  return jsonb_build_object(
    'kind', 'stable_pack',
    'eggs', 1,
    'potions', 1,
    'label', '1x Ovo + 1x Poção de Chocar'
  );
end;
$$;

revoke all on function public.internal_roll_armoire(jsonb) from public, anon, authenticated;

create or replace function public.buy_consumable(p_kind text, p_count integer default 1)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_profile public.profiles%rowtype;
  v_cnt integer := coalesce(p_count, 1);
  v_cost integer;
  v_inv jsonb;
  v_stable jsonb;
  v_metrics jsonb;
  v_eggs integer := 0;
  v_potions integer := 0;
  v_i integer;
  v_rew jsonb;
  v_cosmetic record;
  v_new_names text[] := ARRAY[]::text[];
  v_last_label text := '';
  v_summary text := '';
  v_unowned_cosmetics integer := 0;
begin
  if v_uid is null then raise exception 'UNAUTHENTICATED'; end if;
  perform set_config('habitquest.trusted_rpc', 'on', true);

  if v_cnt < 1 or v_cnt > 10 then raise exception 'INVALID_COUNT'; end if;

  select * into v_profile from public.profiles where id = v_uid for update;
  if not found then raise exception 'PROFILE_NOT_FOUND'; end if;

  v_inv := case when jsonb_typeof(v_profile.inventory) = 'array' then v_profile.inventory else '[]'::jsonb end;
  v_stable := coalesce(v_profile.stable, '{"eggs":0,"potions":0,"pets":{}}'::jsonb);
  v_metrics := coalesce(v_profile.metrics, '{}'::jsonb);

  if p_kind = 'potion' then
    if v_cnt <> 1 then raise exception 'INVALID_COUNT'; end if;
    if v_profile.gold < 15 or v_profile.hp >= v_profile.max_hp then
      raise exception 'CANNOT_BUY_POTION';
    end if;
    update public.profiles
    set gold = gold - 15, hp = least(max_hp, hp + 30)
    where id = v_uid returning * into v_profile;

    if v_profile.party_id is not null then
      insert into public.party_messages (party_id, user_id, username, kind, content)
      values (v_profile.party_id, v_uid, 'Sistema', 'system', '🧪 ' || v_profile.username || ' usou um Tônico de Estamina (+30 STA, -15 GP).');
    end if;
    return jsonb_build_object('profile', to_jsonb(v_profile), 'result', jsonb_build_object('kind', 'potion'));

  elsif p_kind = 'hatch_potion' then
    v_cost := 25 * v_cnt;
    if v_profile.gold < v_cost then raise exception 'INSUFFICIENT_GOLD'; end if;
    v_stable := jsonb_set(v_stable, '{potions}', to_jsonb(coalesce((v_stable->>'potions')::integer, 0) + v_cnt), true);
    update public.profiles set gold = gold - v_cost, stable = v_stable where id = v_uid returning * into v_profile;

    if v_profile.party_id is not null then
      insert into public.party_messages (party_id, user_id, username, kind, content)
      values (v_profile.party_id, v_uid, 'Sistema', 'system', '🧪 ' || v_profile.username || ' comprou ' || v_cnt || 'x Poção de Chocar (-' || v_cost || ' GP).');
    end if;
    return jsonb_build_object('profile', to_jsonb(v_profile), 'result', jsonb_build_object('kind', 'hatch_potion', 'count', v_cnt, 'cost', v_cost));

  elsif p_kind = 'armoire' then
    v_cost := 40 * v_cnt;
    if v_profile.gold < v_cost then raise exception 'INSUFFICIENT_GOLD'; end if;

    for v_i in 1..v_cnt loop
      v_rew := public.internal_roll_armoire(v_inv);
      v_last_label := v_rew->>'label';
      if (v_rew->>'kind') = 'equipment' then
        if not (v_inv ? (v_rew->'item'->>'id')) then
          v_inv := v_inv || jsonb_build_array(v_rew->'item'->>'id');
        end if;
        v_new_names := array_append(v_new_names, v_rew->'item'->>'name');
      else
        v_eggs := v_eggs + coalesce((v_rew->>'eggs')::integer, 0);
        v_potions := v_potions + coalesce((v_rew->>'potions')::integer, 0);
      end if;
    end loop;

    if v_eggs > 0 or v_potions > 0 then
      v_stable := jsonb_set(v_stable, '{eggs}', to_jsonb(coalesce((v_stable->>'eggs')::integer, 0) + v_eggs), true);
      v_stable := jsonb_set(v_stable, '{potions}', to_jsonb(coalesce((v_stable->>'potions')::integer, 0) + v_potions), true);
    end if;
    v_metrics := jsonb_set(v_metrics, '{armoireOpened}', to_jsonb(coalesce((v_metrics->>'armoireOpened')::integer, 0) + v_cnt), true);

    update public.profiles
    set gold = gold - v_cost, inventory = v_inv, stable = v_stable, metrics = v_metrics
    where id = v_uid returning * into v_profile;

    if v_cnt = 1 then
      v_summary := v_last_label;
    else
      v_summary := array_to_string(array_remove(ARRAY[
        case when array_length(v_new_names, 1) > 0 then array_length(v_new_names, 1) || ' equips' else null end,
        case when v_eggs > 0 then v_eggs || ' Ovos' else null end,
        case when v_potions > 0 then v_potions || ' Poções' else null end
      ], null), ', ');
    end if;

    if v_profile.party_id is not null then
      insert into public.party_messages (party_id, user_id, username, kind, content)
      values (
        v_profile.party_id, v_uid, 'Sistema', 'system',
        case when v_cnt = 1 then '🎁 ' || v_profile.username || ' abriu o Armoire Encantado e ganhou: ' || v_summary || '!'
             else '🎁 ' || v_profile.username || ' abriu ' || v_cnt || 'x o Armoire Encantado: ' || v_summary || '!' end
      );
    end if;

    return jsonb_build_object('profile', to_jsonb(v_profile), 'result', jsonb_build_object('kind', 'armoire', 'count', v_cnt, 'summary', v_summary));

  elsif p_kind = 'cosmetic_chest' then
    select count(*)::integer into v_unowned_cosmetics
    from public.game_gear_catalog
    where (str + int + con + per) = 0 and not (v_inv ? id);

    if v_unowned_cosmetics <= 0 then
      raise exception 'COSMETIC_POOL_COMPLETE';
    end if;

    v_cnt := least(v_cnt, v_unowned_cosmetics);
    v_cost := 20 * v_cnt;
    if v_profile.gold < v_cost then raise exception 'INSUFFICIENT_GOLD'; end if;

    for v_i in 1..v_cnt loop
      select id, name into v_cosmetic
      from public.game_gear_catalog
      where (str + int + con + per) = 0 and not (v_inv ? id)
      order by random()
      limit 1;
      exit when not found;
      v_inv := v_inv || jsonb_build_array(v_cosmetic.id);
      v_new_names := array_append(v_new_names, v_cosmetic.name);
      v_last_label := v_cosmetic.name;
    end loop;

    update public.profiles
    set gold = gold - v_cost, inventory = v_inv
    where id = v_uid returning * into v_profile;

    v_summary := case when v_cnt = 1 then v_last_label else array_length(v_new_names, 1) || ' visuais cosméticos' end;

    if v_profile.party_id is not null then
      insert into public.party_messages (party_id, user_id, username, kind, content)
      values (
        v_profile.party_id, v_uid, 'Sistema', 'system',
        '🎭 ' || v_profile.username || ' abriu ' || v_cnt || 'x Baú Cosmético (-' || v_cost || ' GP) e ganhou: ' || v_summary || '!'
      );
    end if;

    return jsonb_build_object('profile', to_jsonb(v_profile), 'result', jsonb_build_object('kind', 'cosmetic_chest', 'count', v_cnt, 'cost', v_cost, 'summary', v_summary));

  else
    raise exception 'INVALID_CONSUMABLE';
  end if;
end;
$$;

revoke all on function public.buy_consumable(text, integer) from public;
grant execute on function public.buy_consumable(text, integer) to authenticated;

-- -----------------------------------------------------------------------------
-- 6. Forja: Custos 2M (1.25x) / Secundários (0.60x) + Reembolso 75% + Caçador +10%
-- -----------------------------------------------------------------------------
create or replace function public.forge_upgrade_item(p_item_id text)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_profile public.profiles%rowtype;
  v_gear record;
  v_inv jsonb;
  v_metrics jsonb;
  v_enh jsonb;
  v_cur_lv integer;
  v_frags integer;
  v_base_frags integer[] := ARRAY[15, 30, 55, 90, 140];
  v_base_golds integer[] := ARRAY[40, 80, 140, 220, 350];
  v_mult numeric;
  v_slot_mult numeric;
  v_cost_frag integer;
  v_cost_gold integer;
  v_attrs jsonb;
  v_max_hp integer;
  v_max_mp integer;
begin
  if v_uid is null then raise exception 'UNAUTHENTICATED'; end if;
  perform set_config('habitquest.trusted_rpc', 'on', true);

  select * into v_gear from public.game_gear_catalog where id = p_item_id;
  if not found or (v_gear.str + v_gear.int + v_gear.con + v_gear.per) < 1 then
    raise exception 'ITEM_NOT_UPGRADEABLE';
  end if;

  select * into v_profile from public.profiles where id = v_uid for update;
  if not found then raise exception 'PROFILE_NOT_FOUND'; end if;

  v_inv := case when jsonb_typeof(v_profile.inventory) = 'array' then v_profile.inventory else '[]'::jsonb end;
  if not (v_inv ? p_item_id) then raise exception 'ITEM_NOT_OWNED'; end if;

  v_metrics := coalesce(v_profile.metrics, '{}'::jsonb);
  v_enh := coalesce(v_metrics->'itemEnhancements', '{}'::jsonb);
  v_cur_lv := greatest(0, coalesce((v_enh->>p_item_id)::integer, 0));
  if v_cur_lv >= 5 then raise exception 'MAX_ENHANCEMENT'; end if;

  v_slot_mult := case
    when coalesce(v_gear.two_handed, false) then 1.25
    when v_gear.slot in ('eyewear', 'body', 'headAccessory', 'back') then 0.60
    else 1.0
  end;
  v_mult := (case v_gear.rarity
    when 'common' then 0.6 when 'uncommon' then 0.85 when 'rare' then 1.0 when 'epic' then 1.5 when 'legendary' then 2.2 else 1.0
  end) * v_slot_mult;

  v_cost_frag := greatest(1, round((v_base_frags[v_cur_lv + 1] * v_mult)::numeric)::integer);
  v_cost_gold := greatest(1, round((v_base_golds[v_cur_lv + 1] * v_mult)::numeric)::integer);
  v_frags := coalesce((v_metrics->>'fragments')::integer, 0);

  if v_frags < v_cost_frag or v_profile.gold < v_cost_gold then
    raise exception 'INSUFFICIENT_FORGE_RESOURCES';
  end if;

  v_enh := jsonb_set(v_enh, ARRAY[p_item_id], to_jsonb(v_cur_lv + 1), true);
  v_metrics := jsonb_set(v_metrics, '{fragments}', to_jsonb(v_frags - v_cost_frag), true);
  v_metrics := jsonb_set(v_metrics, '{itemEnhancements}', v_enh, true);

  v_attrs := public.internal_total_attributes(v_profile.hero_class, v_profile.equipped, v_profile.allocated_stats, v_profile.buffs, v_metrics);
  v_max_hp := 50 + greatest(0, v_profile.level - 1) * 5 + greatest(0, (v_attrs->>'con')::integer) * 2;
  v_max_mp := public.internal_expected_max_mp(v_profile.level, (v_attrs->>'int')::integer);

  update public.profiles
  set gold = gold - v_cost_gold, metrics = v_metrics, max_hp = v_max_hp, hp = least(hp, v_max_hp), max_mp = v_max_mp, mp = least(mp, v_max_mp)
  where id = v_uid returning * into v_profile;

  if v_profile.party_id is not null then
    insert into public.party_messages (party_id, user_id, username, kind, content)
    values (v_profile.party_id, v_uid, 'Sistema', 'system', '⚒️ ' || v_profile.username || ' aprimorou ' || v_gear.name || ' para +' || (v_cur_lv + 1) || '!');
  end if;

  return jsonb_build_object('profile', to_jsonb(v_profile), 'result', jsonb_build_object('itemName', v_gear.name, 'nextLevel', v_cur_lv + 1));
end;
$$;

revoke all on function public.forge_upgrade_item(text) from public;
grant execute on function public.forge_upgrade_item(text) to authenticated;

create or replace function public.forge_salvage_items(p_item_ids text[])
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_profile public.profiles%rowtype;
  v_inv jsonb;
  v_metrics jsonb;
  v_enh jsonb;
  v_deck jsonb;
  v_frag_pct numeric;
  v_frag_mult numeric;
  v_item_id text;
  v_gear record;
  v_power integer;
  v_lv integer;
  v_base integer;
  v_invested integer;
  v_i integer;
  v_mult numeric;
  v_slot_mult numeric;
  v_base_frags integer[] := ARRAY[15, 30, 55, 90, 140];
  v_item_frag integer;
  v_total_frags integer := 0;
  v_salvaged text[] := ARRAY[]::text[];
  v_eq_ids text[] := ARRAY[]::text[];
begin
  if v_uid is null then raise exception 'UNAUTHENTICATED'; end if;
  perform set_config('habitquest.trusted_rpc', 'on', true);

  if coalesce(array_length(p_item_ids, 1), 0) = 0 then raise exception 'EMPTY_SALVAGE_LIST'; end if;

  select * into v_profile from public.profiles where id = v_uid for update;
  if not found then raise exception 'PROFILE_NOT_FOUND'; end if;

  v_inv := case when jsonb_typeof(v_profile.inventory) = 'array' then v_profile.inventory else '[]'::jsonb end;
  v_metrics := coalesce(v_profile.metrics, '{}'::jsonb);
  v_enh := coalesce(v_metrics->'itemEnhancements', '{}'::jsonb);
  v_deck := public.internal_deck_bonuses(v_metrics);
  -- P0 Fix v3.2.0: Somar +10% da passiva do Caçador de Tesouros (treasure_hunter)
  v_frag_pct := greatest(0, coalesce((v_deck->>'fragmentsPct')::numeric, 0))
              + case when v_profile.hero_class = 'treasure_hunter' then 10 else 0 end;
  v_frag_mult := 1.0 + v_frag_pct / 100.0;

  select coalesce(array_agg(v), ARRAY[]::text[]) into v_eq_ids
  from (
    select value as v from jsonb_each_text(coalesce(v_profile.equipped, '{}'::jsonb))
    union all
    select value as v from jsonb_each_text(coalesce(v_profile.costume, '{}'::jsonb))
  ) s where v is not null and v <> '';

  foreach v_item_id in array p_item_ids
  loop
    if v_item_id = any(v_salvaged) then continue; end if;
    if not (v_inv ? v_item_id) then continue; end if;
    if v_item_id = any(v_eq_ids) then continue; end if;

    select * into v_gear from public.game_gear_catalog where id = v_item_id;
    if not found then continue; end if;
    v_power := v_gear.str + v_gear.int + v_gear.con + v_gear.per;
    if v_power < 1 then continue; end if;

    v_lv := least(5, greatest(0, coalesce((v_enh->>v_item_id)::integer, 0)));
    v_base := case v_gear.rarity
      when 'common' then greatest(1, round((1 + v_power * 0.35)::numeric)::integer)
      when 'uncommon' then round((4 + v_power * 0.55)::numeric)::integer
      when 'rare' then round((10 + v_power * 0.85)::numeric)::integer
      when 'epic' then round((24 + v_power * 1.35)::numeric)::integer
      when 'legendary' then round((50 + v_power * 2.0)::numeric)::integer
      else 1
    end;

    v_invested := 0;
    v_slot_mult := case
      when coalesce(v_gear.two_handed, false) then 1.25
      when v_gear.slot in ('eyewear', 'body', 'headAccessory', 'back') then 0.60
      else 1.0
    end;
    v_mult := (case v_gear.rarity
      when 'common' then 0.6 when 'uncommon' then 0.85 when 'rare' then 1.0 when 'epic' then 1.5 when 'legendary' then 2.2 else 1.0
    end) * v_slot_mult;
    for v_i in 1..v_lv loop
      v_invested := v_invested + greatest(1, round((v_base_frags[v_i] * v_mult)::numeric)::integer);
    end loop;

    -- Reembolso permanente de 75% dos fragmentos investidos na Forja (v3.2.0)
    v_item_frag := v_base + round((v_invested * 0.75)::numeric)::integer;
    if v_frag_pct > 0 then
      v_item_frag := round((v_item_frag * v_frag_mult)::numeric)::integer;
    end if;

    v_total_frags := v_total_frags + v_item_frag;
    v_salvaged := array_append(v_salvaged, v_item_id);
    v_enh := v_enh - v_item_id;
  end loop;

  if coalesce(array_length(v_salvaged, 1), 0) = 0 or v_total_frags <= 0 then
    raise exception 'NO_ELIGIBLE_SALVAGE_ITEMS';
  end if;

  select coalesce(jsonb_agg(to_jsonb(t.val) order by t.ord), '[]'::jsonb)
  into v_inv
  from jsonb_array_elements_text(v_inv) with ordinality as t(val, ord)
  where not (t.val = any(v_salvaged));

  v_metrics := jsonb_set(v_metrics, '{fragments}', to_jsonb(coalesce((v_metrics->>'fragments')::integer, 0) + v_total_frags), true);
  v_metrics := jsonb_set(v_metrics, '{itemEnhancements}', v_enh, true);

  update public.profiles set inventory = v_inv, metrics = v_metrics where id = v_uid returning * into v_profile;

  if v_profile.party_id is not null then
    insert into public.party_messages (party_id, user_id, username, kind, content)
    values (v_profile.party_id, v_uid, 'Sistema', 'system', '💎 ' || v_profile.username || ' desfragmentou ' || array_length(v_salvaged, 1) || ' item(ns) e obteve +' || v_total_frags || ' Fragmentos!');
  end if;

  return jsonb_build_object('profile', to_jsonb(v_profile), 'result', jsonb_build_object('count', array_length(v_salvaged, 1), 'fragments', v_total_frags));
end;
$$;

revoke all on function public.forge_salvage_items(text[]) from public;
grant execute on function public.forge_salvage_items(text[]) to authenticated;

-- -----------------------------------------------------------------------------
-- 7. Alocação de Atributos: +5 pts a cada 5 níveis (retroativo) + suporte a +5
-- -----------------------------------------------------------------------------
drop function if exists public.allocate_stat(text);
create or replace function public.allocate_stat(p_stat text, p_amount integer default 1)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_profile public.profiles%rowtype;
  v_alloc jsonb;
  v_spent integer;
  v_total_allowed integer;
  v_free integer;
  v_amt integer := least(20, greatest(1, coalesce(p_amount, 1)));
  v_attrs jsonb;
  v_max_hp integer;
  v_max_mp integer;
begin
  if v_uid is null then raise exception 'UNAUTHENTICATED'; end if;
  perform set_config('habitquest.trusted_rpc', 'on', true);

  if p_stat not in ('str', 'int', 'con', 'per') then raise exception 'INVALID_STAT'; end if;

  select * into v_profile from public.profiles where id = v_uid for update;
  if not found then raise exception 'PROFILE_NOT_FOUND'; end if;

  v_alloc := coalesce(v_profile.allocated_stats, '{"str":0,"int":0,"con":0,"per":0}'::jsonb);
  v_spent := coalesce((v_alloc->>'str')::integer, 0) + coalesce((v_alloc->>'int')::integer, 0)
           + coalesce((v_alloc->>'con')::integer, 0) + coalesce((v_alloc->>'per')::integer, 0);
  v_total_allowed := greatest(0, v_profile.level - 1) + (greatest(1, v_profile.level) / 5) * 5;
  v_free := greatest(0, v_total_allowed - v_spent);
  if v_free <= 0 then raise exception 'NO_FREE_POINTS'; end if;

  v_amt := least(v_amt, v_free);
  v_alloc := jsonb_set(v_alloc, ARRAY[p_stat], to_jsonb(coalesce((v_alloc->>p_stat)::integer, 0) + v_amt), true);
  v_attrs := public.internal_total_attributes(v_profile.hero_class, v_profile.equipped, v_alloc, v_profile.buffs, coalesce(v_profile.metrics, '{}'::jsonb));
  v_max_hp := 50 + greatest(0, v_profile.level - 1) * 5 + greatest(0, (v_attrs->>'con')::integer) * 2;
  v_max_mp := public.internal_expected_max_mp(v_profile.level, (v_attrs->>'int')::integer);

  update public.profiles
  set allocated_stats = v_alloc, max_hp = v_max_hp, hp = least(hp, v_max_hp), max_mp = v_max_mp, mp = least(mp, v_max_mp)
  where id = v_uid returning * into v_profile;

  return jsonb_build_object('profile', to_jsonb(v_profile));
end;
$$;

revoke all on function public.allocate_stat(text, integer) from public;
grant execute on function public.allocate_stat(text, integer) to authenticated;

-- -----------------------------------------------------------------------------
-- 8. Combate & Hábitos: Crit Overcap (Boss only, Ouro 1.50x) & hybridTax 0.96
-- -----------------------------------------------------------------------------

create or replace function public.log_workout_entry(
  p_cardio boolean,
  p_musculacao boolean,
  p_cardio_type text,
  p_km numeric,
  p_duration_minutes integer,
  p_muscle_group text,
  p_notes text
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_profile public.profiles%rowtype;
  v_party public.parties%rowtype;
  v_now timestamptz := now();
  v_now_ms bigint := floor(extract(epoch from v_now) * 1000)::bigint;
  v_today_key text := public.internal_br_day_key(v_now);
  v_cardio boolean := coalesce(p_cardio, false);
  v_musc boolean := coalesce(p_musculacao, false);
  v_ctype text := coalesce(nullif(p_cardio_type, ''), 'running');
  v_km numeric := coalesce(p_km, 0);
  v_dur integer := coalesce(p_duration_minutes, 0);
  v_pace numeric;
  v_speed numeric;
  v_today_musc integer := 0;
  v_today_km_eq numeric := 0;
  v_item jsonb;
  v_ts timestamptz;
  v_entry jsonb;
  v_km_eq numeric := 0;
  v_eff_km numeric := 0;
  v_metrics jsonb;
  v_attrs jsonb;
  v_deck jsonb;
  v_boss_attack integer := 12;
  v_boss_stage integer := 1;
  v_boss_vuln boolean := false;
  v_boss_weak boolean := false;
  v_party_effects jsonb := '[]'::jsonb;
  v_catchup numeric := 1.0;
  v_base_xp numeric;
  v_base_gold numeric;
  v_base_dmg numeric;
  v_effort_scale numeric;
  v_drop_effort numeric;
  v_posture jsonb;
  v_guard integer;
  v_crit_guar boolean;
  v_shadow integer;
  v_level_scale numeric;
  v_exhaust_mult numeric;
  v_vuln_mult numeric;
  v_crit_chance numeric;
  v_is_crit boolean;
  v_crit_mult numeric;
  v_gold_crit_mult numeric;
  v_boss_crit_mult numeric;
  v_crit_overcap numeric;
  v_xp_gain integer;
  v_gold_gain integer;
  v_boss_dmg integer;
  v_mp_gain integer;
  v_stam_loss integer;
  v_prog jsonb;
  v_old_hp integer;
  v_drop_roll numeric;
  v_drop_label text := null;
  v_stable jsonb;
  v_roulette jsonb;
  v_energy numeric;
  v_total_energy numeric;
  v_tokens_earned integer := 0;
  v_uni jsonb;
  v_active_uni text;
  v_boost_ms bigint;
  v_prev_ms bigint;
  v_next_ms bigint;
  v_prev_ready integer := 0;
  v_next_ready integer := 0;
  v_newly_ready integer := 0;
  v_label text;
  v_boss_res jsonb;
  v_claim_res jsonb;
  v_prev_inst_id text;
  v_defeated_ids uuid[];
  v_guard_assist integer := 0;
  v_workout_fury_mult numeric := 1.0;
  v_family text;
  v_is_valid_physical boolean := false;
  v_effort_charges integer := 0;
  v_fury_stacks integer := 0;
  v_fury_mult numeric := 1.0;
  v_passive_day text;
  v_passive_counts jsonb;
begin
  if v_uid is null then raise exception 'UNAUTHENTICATED'; end if;
  perform set_config('habitquest.trusted_rpc', 'on', true);

  if not v_cardio and not v_musc then
    raise exception 'INVALID_WORKOUT: Selecione musculação ou cárdio.';
  end if;

  if v_cardio then
    if v_ctype not in ('running', 'walking', 'cycling', 'hiit') then
      raise exception 'INVALID_CARDIO_TYPE';
    end if;
    if v_ctype = 'hiit' then
      if v_dur < 5 or v_dur > 60 then
        raise exception 'INVALID_HIIT: HIIT requer entre 5 e 60 minutos.';
      end if;
    elsif v_ctype = 'cycling' then
      if v_km < 0.5 or v_km > 45 or v_dur < 3 or v_dur > 360 then
        raise exception 'INVALID_CYCLING: Valores fora do limite permitido (0.5-45km, 3-360min).';
      end if;
      v_speed := v_km / (v_dur::numeric / 60.0);
      if v_speed < 5 or v_speed > 55 then
        raise exception 'UNREAL_CYCLING_SPEED: Velocidade média inválida (% km/h).', round(v_speed, 1);
      end if;
    else
      if v_km < 0.1 or v_km > 15 or v_dur < 2 or v_dur > 300 then
        raise exception 'INVALID_RUN: Valores fora do limite permitido (0.1-15km, 2-300min).';
      end if;
      v_pace := v_dur::numeric / v_km;
      if v_pace < 2.5 or v_pace > 30 then
        raise exception 'UNREAL_RUN_PACE: Pace físico inválido (% min/km).', round(v_pace, 2);
      end if;
    end if;
  end if;

  select * into v_profile from public.profiles where id = v_uid for update;
  if not found then raise exception 'PROFILE_NOT_FOUND'; end if;

  if jsonb_typeof(v_profile.workout_entries) = 'array' then
    for v_item in select jsonb_array_elements(v_profile.workout_entries)
    loop
      v_ts := public.internal_safe_timestamptz(v_item->>'loggedAt');
      if v_ts is not null and public.internal_br_day_key(v_ts) = v_today_key then
        if coalesce((v_item->>'musculacao')::boolean, false) then
          v_today_musc := v_today_musc + 1;
        end if;
        v_today_km_eq := v_today_km_eq + public.internal_cardio_km_eq(v_item);
      end if;
    end loop;
  end if;

  if v_musc and v_today_musc >= 1 then
    raise exception 'DAILY_MUSC_CAP: Limite diário de 1 treino de musculação por dia atingido.';
  end if;

  v_entry := jsonb_strip_nulls(jsonb_build_object(
    'id', gen_random_uuid()::text,
    'cardio', v_cardio,
    'musculacao', v_musc,
    'cardioType', case when v_cardio then v_ctype else null end,
    'km', case when v_cardio and v_ctype <> 'hiit' then v_km else null end,
    'durationMinutes', case when v_cardio then v_dur else null end,
    'muscleGroup', case when v_musc then nullif(left(trim(coalesce(p_muscle_group, '')), 80), '') else null end,
    'notes', nullif(left(trim(coalesce(p_notes, '')), 160), ''),
    'createdAt', to_char(v_now at time zone 'America/Sao_Paulo', 'DD/MM/YYYY, HH24:MI:SS'),
    'loggedAt', v_now::text,
    'rewardApplied', true
  ));

  v_km_eq := case when v_cardio then least(22.5::numeric, greatest(0::numeric, public.internal_cardio_km_eq(v_entry))) else 0::numeric end;
  if v_cardio and not v_musc and v_km_eq <= 0 then
    raise exception 'INVALID_CARDIO_KM_EQ';
  end if;
  if v_cardio and (v_today_km_eq + v_km_eq) > 30 then
    raise exception 'DAILY_CARDIO_CAP: Limite diário de 30 km eq. de cárdio atingido.';
  end if;

  v_metrics := coalesce(v_profile.metrics, '{}'::jsonb);
  v_attrs := public.internal_total_attributes(v_profile.hero_class, v_profile.equipped, v_profile.allocated_stats, v_profile.buffs, v_metrics);
  v_deck := v_attrs->'deck';
  v_family := public.internal_class_family(v_profile.hero_class);

  if v_profile.party_id is not null then
    select * into v_party from public.parties where id = v_profile.party_id;
    if found then
      v_boss_attack := v_party.boss_attack;
      v_boss_stage := coalesce(v_party.boss_stage, 1);
      v_boss_vuln := v_party.boss_vulnerable;
      v_boss_weak := v_party.boss_weakened;
      v_party_effects := case when jsonb_typeof(v_party.status_effects) = 'array' then v_party.status_effects else '[]'::jsonb end;
      v_catchup := public.internal_catch_up_mult(v_profile.party_id, v_profile.level, coalesce((v_metrics->>'peakLevel')::integer, v_profile.level));
    end if;
  end if;

  v_eff_km := case when v_cardio then public.internal_effective_cardio_km(v_km_eq, v_today_km_eq) else 0::numeric end;
  v_base_xp := (case when v_musc then 92 else 0 end) + (case when v_cardio then 21 * v_eff_km else 0 end);
  v_base_gold := (case when v_musc then 14 else 0 end) + (case when v_cardio then 4 * v_eff_km else 0 end);
  v_base_dmg := (case when v_musc then 22 else 0 end) + (case when v_cardio then 8 * v_eff_km else 0 end);
  v_mp_gain := (case when v_musc then 5 else 0 end) + (case when v_cardio then greatest(1, round((v_km_eq * 1.4)::numeric)::integer) else 0 end);
  v_effort_scale := least(1.5::numeric, greatest(0.2::numeric, (case when v_musc then 1.0 else 0.0 end) + v_km_eq / 3.0));
  v_drop_effort := (case when v_musc then 1.5 else 0.0 end) + (v_km_eq * 0.35);

  v_posture := coalesce(v_metrics->'postureState', '{"guardCharges":0,"critGuarantee":false,"shadowCharges":0}'::jsonb);
  v_guard := greatest(0, coalesce((v_posture->>'guardCharges')::integer, 0));
  v_crit_guar := coalesce((v_posture->>'critGuarantee')::boolean, false);
  v_shadow := greatest(0, coalesce((v_posture->>'shadowCharges')::integer, 0));

  v_level_scale := public.internal_level_scale(v_profile.level);
  v_exhaust_mult := case when v_profile.hp <= 0 and not v_crit_guar then 0.7 else 1.0 end;
  v_vuln_mult := case when v_boss_vuln then 1.2 else 1.0 end;
  v_crit_chance := public.internal_crit_chance(v_profile.hero_class, (v_attrs->>'str')::integer, (v_attrs->>'per')::integer, v_shadow, (v_deck->>'critChancePct')::numeric);
  v_crit_overcap := public.internal_crit_overcap_bonus(v_profile.hero_class, (v_attrs->>'str')::integer, (v_attrs->>'per')::integer, v_shadow, (v_deck->>'critChancePct')::numeric);
  v_crit_overcap := coalesce(public.internal_crit_overcap_bonus(v_profile.hero_class, (v_attrs->>'str')::integer, (v_attrs->>'per')::integer, v_shadow, (v_deck->>'critChancePct')::numeric), 0);
  v_is_crit := v_crit_guar or (random()::numeric < v_crit_chance);
  v_crit_mult := case
    when v_crit_guar then (case when v_family = 'warrior' then 1.9 else 1.75 end)
    when v_is_crit then (case when v_family = 'warrior' then 1.65 else 1.5 end)
    else 1.0
  end;
  v_workout_fury_mult := case
    when v_crit_guar and v_profile.hero_class = 'berserker' then 1.35
    when v_crit_guar and v_family = 'warrior' then 1.25
    else 1.0
  end;

  v_fury_stacks := least(3, greatest(0, coalesce((v_metrics->>'furyStacks')::integer, 0)));
  if v_profile.hero_class = 'berserker' and v_fury_stacks > 0 then
    v_fury_mult := 1.0 + v_fury_stacks * 0.05;
  end if;

  v_xp_gain := greatest(1, round((v_base_xp * v_level_scale * greatest(1.0, v_catchup))::numeric)::integer);
  v_gold_crit_mult := case when v_crit_guar then 1.75 when v_is_crit then 1.5 else 1.0 end;
  v_boss_crit_mult := case when v_is_crit then v_crit_mult + v_crit_overcap else 1.0 end;
  v_gold_gain := greatest(1, round((v_base_gold * (1.0 + (v_attrs->>'per')::numeric * 0.02) * (case when v_profile.hero_class = 'treasure_hunter' then 1.2 when v_family = 'rogue' or v_profile.hero_class = 'herald' then 1.1 else 1.0 end) * (case when v_shadow > 0 then (case when v_profile.hero_class = 'treasure_hunter' then 1.3 else 1.15 end) else 1.0 end) * v_gold_crit_mult * v_exhaust_mult * (1.0 + (v_deck->>'goldPct')::numeric / 100.0))::numeric)::integer);
  v_boss_dmg := greatest(1, round((v_base_dmg * (1.0 + (v_attrs->>'str')::numeric * 0.02 + (v_attrs->>'int')::numeric * 0.014 + (v_attrs->>'con')::numeric * 0.012 + (v_attrs->>'per')::numeric * 0.01) * (case when v_family = 'warrior' then 1.05 else 1.0 end) * v_workout_fury_mult * v_fury_mult * v_level_scale * v_boss_crit_mult * v_exhaust_mult * v_vuln_mult * (1.0 + (v_deck->>'bossDamagePct')::numeric / 100.0))::numeric)::integer);

  v_stam_loss := public.internal_compute_stamina_loss(
    v_boss_attack, v_boss_stage, (v_attrs->>'con')::integer, v_profile.hero_class,
    v_boss_weak, v_guard, v_shadow, v_effort_scale,
    greatest(0.7::numeric, 1.0 - (v_deck->>'staminaMitigationPct')::numeric / 100.0),
    v_party_effects
  );

  if v_guard > 0 and v_stam_loss > 0 then
    v_guard_assist := round(((case when v_profile.hero_class = 'guardian' then 24.0 else 18.0 end + (v_attrs->>'con')::numeric * 0.35) * public.internal_skill_level_scale(v_profile.level))::numeric)::integer;
  end if;

  v_old_hp := v_profile.hp;
  v_prog := public.internal_grant_xp_and_resources(
    v_profile.level,
    v_profile.xp,
    greatest(0, v_profile.hp - v_stam_loss),
    public.internal_expected_max_hp(v_profile.level, (v_attrs->>'con')::integer),
    least(public.internal_expected_max_mp(v_profile.level, (v_attrs->>'int')::integer), least(public.internal_expected_max_mp(v_profile.level, (v_attrs->>'int')::integer), v_profile.mp) + v_mp_gain),
    public.internal_expected_max_mp(v_profile.level, (v_attrs->>'int')::integer),
    v_profile.gold,
    v_profile.buffs,
    (v_attrs->>'int')::integer,
    v_xp_gain,
    v_gold_gain,
    false,
    false,
    false,
    (v_attrs->>'con')::integer,
    v_profile.hero_class
  );

  v_stable := coalesce(v_profile.stable, '{"eggs":0,"potions":0,"pets":{}}'::jsonb);
  v_drop_roll := public.internal_effort_drop_chance((v_attrs->>'per')::integer, v_drop_effort, (v_deck->>'dropChancePct')::numeric);
  if random()::numeric <= v_drop_roll then
    if random() < 0.5 then
      v_drop_label := 'Ovo';
      v_stable := jsonb_set(v_stable, '{eggs}', to_jsonb(coalesce((v_stable->>'eggs')::integer, 0) + 1), true);
    else
      v_drop_label := 'Poção de Chocar';
      v_stable := jsonb_set(v_stable, '{potions}', to_jsonb(coalesce((v_stable->>'potions')::integer, 0) + 1), true);
    end if;
  end if;

  -- Hotfix P0 Roleta: escala 0..100 acumulativa idêntica a roulette.ts
  v_roulette := coalesce(v_metrics->'roulette', '{"energy":0,"tokens":0,"pityCounter":0,"totalSpins":0}'::jsonb) - 'energyDayKey';
  if v_now >= '2026-11-27T00:00:00-03:00'::timestamptz then
    v_energy := round(((case when v_musc then 35.0 else 0.0 end) + (case when v_cardio then v_km_eq * 15.0 else 0.0 end))::numeric, 1);
    v_total_energy := coalesce((v_roulette->>'energy')::numeric, 0) + v_energy;
    if v_total_energy >= 100.0 then
      v_tokens_earned := floor(v_total_energy / 100.0)::integer;
      v_total_energy := round((v_total_energy - (v_tokens_earned * 100.0))::numeric, 1);
    else
      v_total_energy := round(v_total_energy::numeric, 1);
    end if;
    v_roulette := jsonb_set(v_roulette, '{tokens}', to_jsonb(coalesce((v_roulette->>'tokens')::integer, 0) + v_tokens_earned), true);
    v_roulette := jsonb_set(v_roulette, '{energy}', to_jsonb(v_total_energy), true);
  end if;

  -- Hotfix P0 Universos: sincroniza e acelera progressByUniverse[activeUniverseId]
  v_uni := public.internal_sync_universe_progress(v_metrics->'universes', v_now_ms);
  v_active_uni := nullif(v_uni->>'activeUniverseId', '');
  if v_active_uni is not null then
    v_boost_ms := round((((case when v_musc then 60.0 else 0.0 end) + (case when v_cardio then v_km_eq * 25.0 else 0.0 end)) * 60000.0)::numeric)::bigint;
    v_prev_ms := greatest(0::bigint, coalesce((v_uni->'progressByUniverse'->>v_active_uni)::bigint, 0));
    v_prev_ready := floor(v_prev_ms / 28800000.0)::integer;
    v_next_ms := least(86400000::bigint, v_prev_ms + v_boost_ms);
    v_next_ready := floor(v_next_ms / 28800000.0)::integer;
    v_newly_ready := greatest(0, v_next_ready - v_prev_ready);
    v_uni := jsonb_set(v_uni, ARRAY['progressByUniverse', v_active_uni], to_jsonb(v_next_ms), true);
    v_uni := jsonb_set(v_uni, '{lastTickAt}', to_jsonb(v_now_ms), true);
  end if;

  if v_stam_loss > 0 then v_guard := greatest(0, v_guard - 1); end if;
  if v_shadow > 0 then v_shadow := greatest(0, v_shadow - 1); end if;
  v_crit_guar := false;

  v_is_valid_physical := v_musc or v_km_eq >= 2.0 or (v_ctype = 'hiit' and v_dur >= 20);
  if coalesce(v_metrics->>'effortChargesDayKey', '') = v_today_key then
    v_effort_charges := coalesce((v_metrics->>'effortCharges')::integer, 0);
  else
    v_effort_charges := 0;
  end if;
  if v_is_valid_physical then
    v_effort_charges := least(2, v_effort_charges + 1);
    v_metrics := public.internal_advance_class_trial(v_metrics, 'workouts', 1);
    if v_profile.hero_class = 'berserker' then
      v_fury_stacks := least(3, v_fury_stacks + 1);
      v_metrics := jsonb_set(v_metrics, '{furyStacks}', to_jsonb(v_fury_stacks), true);
    end if;
    v_passive_day := coalesce(v_metrics->'dailyPassiveTriggers'->>'dayKey', '');
    v_passive_counts := case when v_passive_day = v_today_key then coalesce(v_metrics->'dailyPassiveTriggers'->'counts', '{}'::jsonb) else '{}'::jsonb end;
    if v_profile.hero_class in ('arcane_blade', 'templar', 'war_mage') and coalesce((v_passive_counts->>v_profile.hero_class)::integer, 0) < 2 then
      v_passive_counts := jsonb_set(v_passive_counts, array[v_profile.hero_class], to_jsonb(coalesce((v_passive_counts->>v_profile.hero_class)::integer, 0) + 1), true);
      v_metrics := jsonb_set(v_metrics, '{dailyPassiveTriggers}', jsonb_build_object('dayKey', v_today_key, 'counts', v_passive_counts), true);
    end if;
  end if;
  v_metrics := jsonb_set(v_metrics, '{effortCharges}', to_jsonb(v_effort_charges), true);
  v_metrics := jsonb_set(v_metrics, '{effortChargesDayKey}', to_jsonb(v_today_key), true);

  if v_guard > 0 then v_metrics := public.internal_advance_class_trial(v_metrics, 'guarded_actions', 1); end if;
  if v_shadow > 0 then v_metrics := public.internal_advance_class_trial(v_metrics, 'shadow_actions', 1); end if;
  v_metrics := public.internal_advance_class_trial(v_metrics, 'gold_earned', v_gold_gain);

  v_metrics := jsonb_set(v_metrics, '{tasksCompleted}', to_jsonb(coalesce((v_metrics->>'tasksCompleted')::integer, 0) + 1), true);
  v_metrics := jsonb_set(v_metrics, '{totalGoldEarned}', to_jsonb(coalesce((v_metrics->>'totalGoldEarned')::integer, 0) + v_gold_gain), true);
  v_metrics := jsonb_set(v_metrics, '{peakLevel}', to_jsonb(greatest(coalesce((v_metrics->>'peakLevel')::integer, 1), (v_prog->>'level')::integer)), true);
  if v_is_crit then
    v_metrics := jsonb_set(v_metrics, '{criticalHits}', to_jsonb(coalesce((v_metrics->>'criticalHits')::integer, 0) + 1), true);
  end if;
  v_metrics := jsonb_set(v_metrics, '{postureState}', jsonb_build_object('guardCharges', v_guard, 'critGuarantee', v_crit_guar, 'shadowCharges', v_shadow), true);
  v_metrics := jsonb_set(v_metrics, '{roulette}', v_roulette, true);
  v_metrics := jsonb_set(v_metrics, '{universes}', v_uni, true);
  if v_party.id is not null then
    v_prev_inst_id := coalesce(v_metrics->>'currentBossInstanceId', '');
    v_metrics := jsonb_set(v_metrics, '{totalBossDamage}', to_jsonb(coalesce((v_metrics->>'totalBossDamage')::integer, 0) + v_boss_dmg), true);
    v_metrics := jsonb_set(v_metrics, '{currentBossStage}', to_jsonb(v_party.boss_stage), true);
    v_metrics := jsonb_set(v_metrics, '{currentBossInstanceId}', to_jsonb(v_party.boss_instance_id::text), true);
    v_metrics := jsonb_set(v_metrics, '{currentBossDamage}', to_jsonb(
      (case when v_prev_inst_id = v_party.boss_instance_id::text then coalesce((v_metrics->>'currentBossDamage')::integer, 0) else 0 end) + v_boss_dmg
    ), true);
    v_metrics := jsonb_set(v_metrics, '{currentBossAssist}', to_jsonb(
      (case when v_prev_inst_id = v_party.boss_instance_id::text then coalesce((v_metrics->>'currentBossAssist')::integer, 0) else 0 end) + v_guard_assist
    ), true);
    v_metrics := jsonb_set(v_metrics, '{currentBossRealHabits}', to_jsonb(
      (case when v_prev_inst_id = v_party.boss_instance_id::text then coalesce((v_metrics->>'currentBossRealHabits')::integer, 0) else 0 end) + 1
    ), true);
  end if;

  update public.profiles
  set
    level = (v_prog->>'level')::integer,
    xp = (v_prog->>'xp')::integer,
    xp_to_next = (v_prog->>'xp_to_next')::integer,
    hp = (v_prog->>'hp')::integer,
    max_hp = (v_prog->>'max_hp')::integer,
    mp = (v_prog->>'mp')::integer,
    max_mp = (v_prog->>'max_mp')::integer,
    gold = (v_prog->>'gold')::integer,
    stable = v_stable,
    metrics = v_metrics,
    workout_entries = jsonb_build_array(v_entry) || (case when jsonb_typeof(workout_entries) = 'array' then workout_entries else '[]'::jsonb end)
  where id = v_uid
  returning * into v_profile;

  v_label := array_to_string(array_remove(ARRAY[
    case when v_cardio then 'Cárdio ' || v_km_eq || ' km eq.' else null end,
    case when v_musc then (case when v_dur > 0 then 'Musculação (' || v_dur || ' min)' else 'Musculação' end) else null end
  ], null), ' + ');

  if v_party.id is not null then
    insert into public.party_messages (party_id, user_id, username, kind, content)
    values (v_party.id, v_uid, 'Sistema', 'system', '💪 ' || v_profile.username || ' registrou Treino: ' || v_label || '.');

    v_boss_res := public.internal_apply_boss_damage(v_party.id, v_uid, v_profile.username, v_boss_dmg, v_guard_assist, 'Treino: ' || v_label, true);
    if v_drop_label is not null then
      insert into public.party_messages (party_id, user_id, username, kind, content)
      values (v_party.id, v_uid, 'Sistema', 'system', '🎁 ' || v_profile.username || ' encontrou: ' || v_drop_label || '!');
    end if;
    if v_tokens_earned > 0 then
      insert into public.party_messages (party_id, user_id, username, kind, content)
      values (v_party.id, v_uid, 'Sistema', 'system', '🎡 ' || v_profile.username || ' ganhou +' || v_tokens_earned || ' Ficha(s) da Roleta!');
    end if;
    if v_newly_ready > 0 then
      insert into public.party_messages (party_id, user_id, username, kind, content)
      values (v_party.id, v_uid, 'Sistema', 'system', '🌌 ' || v_profile.username || ' completou +' || v_newly_ready || ' carta(s) na Expedição!');
    end if;

    if coalesce((v_boss_res->>'defeated')::boolean, false) then
      select array_agg(val::uuid) into v_defeated_ids from jsonb_array_elements_text(v_boss_res->'defeatIds') val;
      v_claim_res := public.internal_claim_boss_defeats_for_user(v_uid, v_defeated_ids, true);
      select * into v_profile from public.profiles where id = v_uid;
      select * into v_party from public.parties where id = v_profile.party_id;
    else
      if coalesce((v_prog->>'leveledUp')::boolean, false) then
        insert into public.party_messages (party_id, user_id, username, kind, content)
        values (v_party.id, v_uid, 'Sistema', 'system', '🎉 ' || v_profile.username || ' alcançou o Nível ' || v_profile.level || '!');
      end if;
      if v_old_hp > 0 and v_profile.hp = 0 then
        insert into public.party_messages (party_id, user_id, username, kind, content)
        values (v_party.id, v_uid, 'Sistema', 'system', '⚠️ ' || v_profile.username || ' ficou Exausto (0 Estamina)!');
      end if;
      select * into v_party from public.parties where id = v_profile.party_id;
    end if;
  end if;

  return jsonb_build_object(
    'profile', to_jsonb(v_profile),
    'party', to_jsonb(v_party),
    'result', jsonb_build_object(
      'deltaXp', v_xp_gain,
      'deltaGold', v_gold_gain,
      'staminaLost', v_stam_loss,
      'bossDamage', v_boss_dmg,
      'isCritical', v_is_crit,
      'leveledUp', coalesce((v_prog->>'leveledUp')::boolean, false) or coalesce((v_claim_res->>'leveledUp')::boolean, false),
      'nextLevel', v_profile.level,
      'becameExhausted', (v_old_hp > 0 and v_profile.hp = 0),
      'dropLabel', v_drop_label,
      'bossDefeated', coalesce((v_boss_res->>'defeated')::boolean, false),
      'bossName', coalesce(v_boss_res->>'defeatedBossName', v_party.boss_name, ''),
      'nextBossName', v_party.boss_name
    )
  );
end;
$$;

revoke all on function public.log_workout_entry(boolean, boolean, text, numeric, integer, text, text) from public;
grant execute on function public.log_workout_entry(boolean, boolean, text, numeric, integer, text, text) to authenticated;



create or replace function public.log_study_entry(
  p_subject text,
  p_minutes integer,
  p_did_questions boolean,
  p_questions_done integer
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_profile public.profiles%rowtype;
  v_party public.parties%rowtype;
  v_now timestamptz := now();
  v_now_ms bigint := floor(extract(epoch from v_now) * 1000)::bigint;
  v_today_key text := public.internal_br_day_key(v_now);
  v_mins integer := greatest(0, coalesce(p_minutes, 0));
  v_qs integer := case when coalesce(p_did_questions, false) then greatest(0, coalesce(p_questions_done, 0)) else 0 end;
  v_did_q boolean := coalesce(p_did_questions, false) and v_qs > 0;
  v_subject text := left(btrim(coalesce(p_subject, '')), 120);
  v_today_mins integer := 0;
  v_today_qs integer := 0;
  v_item jsonb;
  v_ts timestamptz;
  v_metrics jsonb;
  v_attrs jsonb;
  v_deck jsonb;
  v_boss_attack integer := 12;
  v_boss_stage integer := 1;
  v_boss_vuln boolean := false;
  v_boss_weak boolean := false;
  v_party_effects jsonb := '[]'::jsonb;
  v_total_factor numeric;
  v_effort_scale numeric;
  v_catchup numeric := 1.0;
  v_posture jsonb;
  v_guard integer;
  v_crit_guar boolean;
  v_shadow integer;
  v_exhaust_mult numeric;
  v_vuln_mult numeric;
  v_level_scale numeric;
  v_crit_chance numeric;
  v_is_crit boolean;
  v_crit_mult numeric;
  v_gold_crit_mult numeric;
  v_boss_crit_mult numeric;
  v_crit_overcap numeric;
  v_xp_gain integer;
  v_gold_gain integer;
  v_boss_dmg integer;
  v_mp_gain integer;
  v_stam_loss integer;
  v_prog jsonb;
  v_old_hp integer;
  v_old_mp integer;
  v_drop_roll numeric;
  v_drop_kind text := null;
  v_drop_label text := null;
  v_roulette jsonb;
  v_energy numeric;
  v_total_energy numeric;
  v_tokens_earned integer := 0;
  v_uni jsonb;
  v_active_uni text;
  v_boost_ms bigint;
  v_prev_ms bigint;
  v_next_ms bigint;
  v_prev_ready integer := 0;
  v_next_ready integer := 0;
  v_newly_ready integer := 0;
  v_entry jsonb;
  v_label text;
  v_parts text[] := ARRAY[]::text[];
  v_boss_res jsonb;
  v_claim_res jsonb;
  v_prev_inst_id text;
  v_defeated_ids uuid[];
  v_stable jsonb;
  v_status_effects jsonb := '[]'::jsonb;
  v_has_overcharge boolean := false;
  v_overcharge_mult numeric := 1.0;
  v_guard_assist integer := 0;
  v_family text;
  v_study_eq_mins integer := 0;
  v_effort_charges integer := 0;
  v_effort_gain integer := 0;
  v_passive_day text;
  v_passive_counts jsonb;
  v_oracle_heal integer := 0;
begin
  if v_uid is null then raise exception 'UNAUTHENTICATED'; end if;
  perform set_config('habitquest.trusted_rpc', 'on', true);

  if v_mins <= 0 and not v_did_q then
    raise exception 'INVALID_STUDY_INPUT: Informe tempo de teoria ou questões.';
  end if;
  if v_mins > 480 then
    raise exception 'STUDY_MAX_ENTRY: Máximo de 480 min (8h) por lançamento.';
  end if;
  if v_qs > 250 then
    raise exception 'STUDY_MAX_QUESTIONS: Máximo de 250 questões por lançamento.';
  end if;

  select * into v_profile from public.profiles where id = v_uid for update;
  if not found then raise exception 'PROFILE_NOT_FOUND'; end if;

  if jsonb_typeof(v_profile.study_entries) = 'array' then
    for v_item in select jsonb_array_elements(v_profile.study_entries)
    loop
      v_ts := public.internal_safe_timestamptz(v_item->>'loggedAt');
      if v_ts is not null and public.internal_br_day_key(v_ts) = v_today_key then
        v_today_mins := v_today_mins + greatest(0, coalesce((v_item->>'minutes')::integer, 0));
        if coalesce((v_item->>'didQuestions')::boolean, false) then
          v_today_qs := v_today_qs + greatest(0, coalesce((v_item->>'questionsDone')::integer, 0));
        end if;
      end if;
    end loop;
  end if;

  if v_mins > 0 and (v_today_mins + v_mins) > 960 then
    raise exception 'DAILY_STUDY_CAP: Limite diário de 960 min (16h) atingido (restam % min hoje).', greatest(0, 960 - v_today_mins);
  end if;
  if v_qs > 0 and (v_today_qs + v_qs) > 600 then
    raise exception 'DAILY_QUESTIONS_CAP: Limite diário de 600 questões atingido (restam % hoje).', greatest(0, 600 - v_today_qs);
  end if;

  v_metrics := coalesce(v_profile.metrics, '{}'::jsonb);
  v_family := public.internal_class_family(v_profile.hero_class);

  if v_profile.party_id is not null then
    select * into v_party from public.parties where id = v_profile.party_id;
    if found then
      v_boss_attack := v_party.boss_attack;
      v_boss_stage := coalesce(v_party.boss_stage, 1);
      v_boss_vuln := v_party.boss_vulnerable;
      v_boss_weak := v_party.boss_weakened;
      v_party_effects := case when jsonb_typeof(v_party.status_effects) = 'array' then v_party.status_effects else '[]'::jsonb end;
    end if;
  end if;

  v_posture := coalesce(v_metrics->'postureState', '{"guardCharges":0,"critGuarantee":false,"shadowCharges":0}'::jsonb);
  v_guard := greatest(0, coalesce((v_posture->>'guardCharges')::integer, 0));
  v_crit_guar := coalesce((v_posture->>'critGuarantee')::boolean, false);
  v_shadow := greatest(0, coalesce((v_posture->>'shadowCharges')::integer, 0));

  v_attrs := public.internal_total_attributes(v_profile.hero_class, v_profile.equipped, v_profile.allocated_stats, v_profile.buffs, v_metrics);
  v_deck := v_attrs->'deck';
  v_catchup := public.internal_catch_up_mult(v_profile.party_id, v_profile.level, coalesce((v_metrics->>'peakLevel')::integer, v_profile.level));

  v_total_factor := least(20.0::numeric, (v_mins::numeric / 30.0) + (v_qs::numeric * 0.06));
  v_effort_scale := least(1.5::numeric, greatest(0.15::numeric, v_total_factor / 2.0));

  v_status_effects := case when jsonb_typeof(v_metrics->'statusEffects') = 'array' then v_metrics->'statusEffects' else '[]'::jsonb end;
  select exists (
    select 1 from jsonb_array_elements(v_status_effects) elem where elem->>'id' = 'arcane_overcharge'
  ) into v_has_overcharge;
  v_overcharge_mult := case when v_has_overcharge then 1.0 + (public.internal_arcane_overcharge_pct((v_attrs->>'int')::integer)::numeric / 100.0) else 1.0 end;

  v_exhaust_mult := case when v_profile.hp <= 0 and not v_crit_guar and not v_has_overcharge then 0.7 else 1.0 end;
  v_vuln_mult := case when v_boss_vuln then 1.2 else 1.0 end;
  v_level_scale := public.internal_level_scale(v_profile.level);
  v_crit_chance := public.internal_crit_chance(
    v_profile.hero_class,
    (v_attrs->>'str')::integer,
    (v_attrs->>'per')::integer,
    v_shadow,
    (v_deck->>'critChancePct')::numeric
  );
  v_crit_overcap := coalesce(public.internal_crit_overcap_bonus(v_profile.hero_class, (v_attrs->>'str')::integer, (v_attrs->>'per')::integer, v_shadow, (v_deck->>'critChancePct')::numeric), 0);
  v_is_crit := v_crit_guar or (random()::numeric < v_crit_chance);
  v_crit_mult := case
    when v_crit_guar then (case when v_family = 'warrior' then 1.9 else 1.75 end)
    when v_is_crit then (case when v_family = 'warrior' then 1.65 else 1.5 end)
    else 1.0
  end;

  v_xp_gain := greatest(1, round(((34.0 * v_total_factor) * v_level_scale * greatest(1.0, v_catchup))::numeric)::integer);
  v_gold_crit_mult := case when v_crit_guar then 1.75 when v_is_crit then 1.5 else 1.0 end;
  v_boss_crit_mult := case when v_is_crit then v_crit_mult + v_crit_overcap else 1.0 end;
  v_gold_gain := greatest(1, round(((6.0 * v_total_factor) * (1.0 + (v_attrs->>'per')::numeric * 0.02) * (case when v_profile.hero_class = 'treasure_hunter' then 1.2 when v_family = 'rogue' or v_profile.hero_class = 'herald' then 1.1 else 1.0 end) * (case when v_shadow > 0 then (case when v_profile.hero_class = 'treasure_hunter' then 1.3 else 1.15 end) else 1.0 end) * v_gold_crit_mult * v_exhaust_mult * (1.0 + (v_deck->>'goldPct')::numeric / 100.0))::numeric)::integer);
  v_boss_dmg := greatest(1, round(((11.0 * v_total_factor) * (1.0 + (v_attrs->>'str')::numeric * 0.02 + (v_attrs->>'int')::numeric * 0.014 + (v_attrs->>'con')::numeric * 0.012 + (v_attrs->>'per')::numeric * 0.01) * (case when v_family = 'warrior' then 1.05 else 1.0 end) * v_overcharge_mult * v_level_scale * v_boss_crit_mult * v_exhaust_mult * v_vuln_mult * (1.0 + (v_deck->>'bossDamagePct')::numeric / 100.0))::numeric)::integer);
  v_mp_gain := case when v_total_factor > 0 then greatest(1, round((2.2 * v_total_factor)::numeric)::integer) else 0 end;

  v_stam_loss := public.internal_compute_stamina_loss(
    v_boss_attack, v_boss_stage, (v_attrs->>'con')::integer, v_profile.hero_class,
    v_boss_weak, v_guard, v_shadow, v_effort_scale,
    greatest(0.7::numeric, 1.0 - (v_deck->>'staminaMitigationPct')::numeric / 100.0),
    v_party_effects
  );

  if v_guard > 0 and v_stam_loss > 0 then
    v_guard_assist := round(((case when v_profile.hero_class = 'guardian' then 24.0 else 18.0 end + (v_attrs->>'con')::numeric * 0.35) * public.internal_skill_level_scale(v_profile.level))::numeric)::integer;
  end if;

  v_old_hp := v_profile.hp;
  v_old_mp := v_profile.mp;
  v_prog := public.internal_grant_xp_and_resources(
    v_profile.level,
    v_profile.xp,
    greatest(0, v_profile.hp - v_stam_loss),
    public.internal_expected_max_hp(v_profile.level, (v_attrs->>'con')::integer),
    least(public.internal_expected_max_mp(v_profile.level, (v_attrs->>'int')::integer), least(public.internal_expected_max_mp(v_profile.level, (v_attrs->>'int')::integer), v_profile.mp) + v_mp_gain),
    public.internal_expected_max_mp(v_profile.level, (v_attrs->>'int')::integer),
    v_profile.gold,
    v_profile.buffs,
    (v_attrs->>'int')::integer,
    v_xp_gain,
    v_gold_gain,
    false,
    false,
    false,
    (v_attrs->>'con')::integer,
    v_profile.hero_class
  );

  v_stable := coalesce(v_profile.stable, '{"eggs":0,"potions":0,"pets":{}}'::jsonb);
  v_drop_roll := public.internal_effort_drop_chance((v_attrs->>'per')::integer, v_total_factor, (v_deck->>'dropChancePct')::numeric);
  if random()::numeric <= v_drop_roll then
    if random() < 0.5 then
      v_drop_kind := 'eggs'; v_drop_label := 'Ovo';
    else
      v_drop_kind := 'potions'; v_drop_label := 'Poção de Chocar';
    end if;
    v_stable := jsonb_set(v_stable, ARRAY[v_drop_kind], to_jsonb(coalesce((v_stable->>v_drop_kind)::integer, 0) + 1), true);
  end if;

  -- Hotfix P0 Roleta: escala 0..100 acumulativa idêntica a roulette.ts
  v_roulette := coalesce(v_metrics->'roulette', '{"energy":0,"tokens":0,"pityCounter":0,"totalSpins":0}'::jsonb) - 'energyDayKey';
  if v_now >= '2026-11-27T00:00:00-03:00'::timestamptz then
    v_energy := round(((v_mins::numeric * 0.5) + (case when v_did_q then v_qs::numeric * 1.2 else 0.0 end))::numeric, 1);
    v_total_energy := coalesce((v_roulette->>'energy')::numeric, 0) + v_energy;
    if v_total_energy >= 100.0 then
      v_tokens_earned := floor(v_total_energy / 100.0)::integer;
      v_total_energy := round((v_total_energy - (v_tokens_earned * 100.0))::numeric, 1);
    else
      v_total_energy := round(v_total_energy::numeric, 1);
    end if;
    v_roulette := jsonb_set(v_roulette, '{tokens}', to_jsonb(coalesce((v_roulette->>'tokens')::integer, 0) + v_tokens_earned), true);
    v_roulette := jsonb_set(v_roulette, '{energy}', to_jsonb(v_total_energy), true);
  end if;

  -- Hotfix P0 Universos: sincroniza e acelera progressByUniverse[activeUniverseId]
  v_uni := public.internal_sync_universe_progress(v_metrics->'universes', v_now_ms);
  v_active_uni := nullif(v_uni->>'activeUniverseId', '');
  if v_active_uni is not null then
    v_boost_ms := round(((v_mins::numeric + (case when v_did_q then v_qs::numeric * 2.0 else 0.0 end)) * 60000.0)::numeric)::bigint;
    v_prev_ms := greatest(0::bigint, coalesce((v_uni->'progressByUniverse'->>v_active_uni)::bigint, 0));
    v_prev_ready := floor(v_prev_ms / 28800000.0)::integer;
    v_next_ms := least(86400000::bigint, v_prev_ms + v_boost_ms);
    v_next_ready := floor(v_next_ms / 28800000.0)::integer;
    v_newly_ready := greatest(0, v_next_ready - v_prev_ready);
    v_uni := jsonb_set(v_uni, ARRAY['progressByUniverse', v_active_uni], to_jsonb(v_next_ms), true);
    v_uni := jsonb_set(v_uni, '{lastTickAt}', to_jsonb(v_now_ms), true);
  end if;

  if v_stam_loss > 0 then v_guard := greatest(0, v_guard - 1); end if;
  if v_shadow > 0 then v_shadow := greatest(0, v_shadow - 1); end if;
  v_crit_guar := false;
  if v_has_overcharge then
    select coalesce(jsonb_agg(elem), '[]'::jsonb) into v_status_effects
    from jsonb_array_elements(v_status_effects) elem
    where elem->>'id' <> 'arcane_overcharge';
    v_metrics := jsonb_set(v_metrics, '{statusEffects}', v_status_effects, true);
    v_metrics := public.internal_advance_class_trial(v_metrics, 'overcharged_studies', 1);
  end if;

  v_study_eq_mins := v_mins + round((v_qs * 1.8)::numeric)::integer;
  v_metrics := public.internal_advance_class_trial(v_metrics, 'study_minutes', greatest(1, v_study_eq_mins));
  v_metrics := public.internal_advance_class_trial(v_metrics, 'gold_earned', v_gold_gain);

  if coalesce(v_metrics->>'effortChargesDayKey', '') = v_today_key then
    v_effort_charges := coalesce((v_metrics->>'effortCharges')::integer, 0);
  else
    v_effort_charges := 0;
  end if;
  if v_mins >= 60 or v_qs >= 50 then
    v_effort_gain := 2;
  elsif v_mins >= 30 or v_qs >= 25 then
    v_effort_gain := 1;
  end if;
  if v_effort_gain > 0 then
    v_effort_charges := least(2, v_effort_charges + v_effort_gain);
    v_passive_day := coalesce(v_metrics->'dailyPassiveTriggers'->>'dayKey', '');
    v_passive_counts := case when v_passive_day = v_today_key then coalesce(v_metrics->'dailyPassiveTriggers'->'counts', '{}'::jsonb) else '{}'::jsonb end;
    if v_profile.hero_class = 'oracle' and coalesce((v_passive_counts->>'oracle')::integer, 0) < 2 then
      v_oracle_heal := greatest(5, round(((v_prog->>'max_hp')::integer * 0.10)::numeric)::integer);
      v_prog := jsonb_set(v_prog, '{hp}', to_jsonb(least((v_prog->>'max_hp')::integer, (v_prog->>'hp')::integer + v_oracle_heal)), true);
      v_passive_counts := jsonb_set(v_passive_counts, '{oracle}', to_jsonb(coalesce((v_passive_counts->>'oracle')::integer, 0) + 1), true);
      v_metrics := jsonb_set(v_metrics, '{dailyPassiveTriggers}', jsonb_build_object('dayKey', v_today_key, 'counts', v_passive_counts), true);
    elsif v_profile.hero_class in ('arcane_blade', 'war_mage') and coalesce((v_passive_counts->>v_profile.hero_class)::integer, 0) < 2 then
      v_passive_counts := jsonb_set(v_passive_counts, array[v_profile.hero_class], to_jsonb(coalesce((v_passive_counts->>v_profile.hero_class)::integer, 0) + 1), true);
      v_metrics := jsonb_set(v_metrics, '{dailyPassiveTriggers}', jsonb_build_object('dayKey', v_today_key, 'counts', v_passive_counts), true);
    end if;
  end if;
  v_metrics := jsonb_set(v_metrics, '{effortCharges}', to_jsonb(v_effort_charges), true);
  v_metrics := jsonb_set(v_metrics, '{effortChargesDayKey}', to_jsonb(v_today_key), true);

  v_metrics := jsonb_set(v_metrics, '{tasksCompleted}', to_jsonb(coalesce((v_metrics->>'tasksCompleted')::integer, 0) + 1), true);
  v_metrics := jsonb_set(v_metrics, '{totalGoldEarned}', to_jsonb(coalesce((v_metrics->>'totalGoldEarned')::integer, 0) + v_gold_gain), true);
  v_metrics := jsonb_set(v_metrics, '{peakLevel}', to_jsonb(greatest(coalesce((v_metrics->>'peakLevel')::integer, 1), (v_prog->>'level')::integer)), true);
  if v_is_crit then
    v_metrics := jsonb_set(v_metrics, '{criticalHits}', to_jsonb(coalesce((v_metrics->>'criticalHits')::integer, 0) + 1), true);
  end if;
  v_metrics := jsonb_set(v_metrics, '{postureState}', jsonb_build_object('guardCharges', v_guard, 'critGuarantee', v_crit_guar, 'shadowCharges', v_shadow), true);
  v_metrics := jsonb_set(v_metrics, '{roulette}', v_roulette, true);
  v_metrics := jsonb_set(v_metrics, '{universes}', v_uni, true);
  if v_party.id is not null then
    v_prev_inst_id := coalesce(v_metrics->>'currentBossInstanceId', '');
    v_metrics := jsonb_set(v_metrics, '{totalBossDamage}', to_jsonb(coalesce((v_metrics->>'totalBossDamage')::integer, 0) + v_boss_dmg), true);
    v_metrics := jsonb_set(v_metrics, '{currentBossStage}', to_jsonb(v_party.boss_stage), true);
    v_metrics := jsonb_set(v_metrics, '{currentBossInstanceId}', to_jsonb(v_party.boss_instance_id::text), true);
    v_metrics := jsonb_set(v_metrics, '{currentBossDamage}', to_jsonb(
      (case when v_prev_inst_id = v_party.boss_instance_id::text then coalesce((v_metrics->>'currentBossDamage')::integer, 0) else 0 end) + v_boss_dmg
    ), true);
    v_metrics := jsonb_set(v_metrics, '{currentBossAssist}', to_jsonb(
      (case when v_prev_inst_id = v_party.boss_instance_id::text then coalesce((v_metrics->>'currentBossAssist')::integer, 0) else 0 end) + v_guard_assist
    ), true);
    v_metrics := jsonb_set(v_metrics, '{currentBossRealHabits}', to_jsonb(
      (case when v_prev_inst_id = v_party.boss_instance_id::text then coalesce((v_metrics->>'currentBossRealHabits')::integer, 0) else 0 end) + 1
    ), true);
  end if;

  v_entry := jsonb_build_object(
    'id', gen_random_uuid()::text,
    'subject', case when v_subject = '' then 'Estudo Geral' else v_subject end,
    'minutes', v_mins,
    'didQuestions', v_did_q,
    'questionsDone', case when v_did_q then v_qs else 0 end,
    'createdAt', to_char(v_now at time zone 'America/Sao_Paulo', 'DD/MM/YYYY, HH24:MI:SS'),
    'loggedAt', v_now::text,
    'rewardApplied', true
  );

  update public.profiles
  set
    level = (v_prog->>'level')::integer,
    xp = (v_prog->>'xp')::integer,
    xp_to_next = (v_prog->>'xp_to_next')::integer,
    hp = (v_prog->>'hp')::integer,
    max_hp = (v_prog->>'max_hp')::integer,
    mp = (v_prog->>'mp')::integer,
    max_mp = (v_prog->>'max_mp')::integer,
    gold = (v_prog->>'gold')::integer,
    stable = v_stable,
    metrics = v_metrics,
    study_entries = jsonb_build_array(v_entry) || (case when jsonb_typeof(study_entries) = 'array' then study_entries else '[]'::jsonb end)
  where id = v_uid
  returning * into v_profile;

  if v_did_q and v_mins > 0 then
    v_label := 'Estudo + Questões';
  elsif v_did_q and v_mins <= 0 then
    v_label := 'Bateria de Questões';
  else
    v_label := 'Estudo Teórico';
  end if;
  if v_mins > 0 then v_parts := array_append(v_parts, v_mins || ' min'); end if;
  if v_did_q then v_parts := array_append(v_parts, v_qs || ' questões'); end if;

  if v_party.id is not null then
    insert into public.party_messages (party_id, user_id, username, kind, content)
    values (v_party.id, v_uid, 'Sistema', 'system', v_profile.username || ' registrou ' || v_label || ' (' || array_to_string(v_parts, ', ') || ').');

    v_boss_res := public.internal_apply_boss_damage(v_party.id, v_uid, v_profile.username, v_boss_dmg, v_guard_assist, v_label, true);
    if v_drop_label is not null then
      insert into public.party_messages (party_id, user_id, username, kind, content)
      values (v_party.id, v_uid, 'Sistema', 'system', '🎁 ' || v_profile.username || ' encontrou: ' || v_drop_label || '!');
    end if;
    if v_tokens_earned > 0 then
      insert into public.party_messages (party_id, user_id, username, kind, content)
      values (v_party.id, v_uid, 'Sistema', 'system', '🎡 ' || v_profile.username || ' ganhou +' || v_tokens_earned || ' Ficha(s) da Roleta!');
    end if;
    if v_newly_ready > 0 then
      insert into public.party_messages (party_id, user_id, username, kind, content)
      values (v_party.id, v_uid, 'Sistema', 'system', '🌌 ' || v_profile.username || ' completou +' || v_newly_ready || ' carta(s) na Expedição!');
    end if;

    if coalesce((v_boss_res->>'defeated')::boolean, false) then
      select array_agg(val::uuid) into v_defeated_ids from jsonb_array_elements_text(v_boss_res->'defeatIds') val;
      v_claim_res := public.internal_claim_boss_defeats_for_user(v_uid, v_defeated_ids, true);
      select * into v_profile from public.profiles where id = v_uid;
      select * into v_party from public.parties where id = v_profile.party_id;
    else
      if coalesce((v_prog->>'leveledUp')::boolean, false) then
        insert into public.party_messages (party_id, user_id, username, kind, content)
        values (v_party.id, v_uid, 'Sistema', 'system', '🎉 ' || v_profile.username || ' alcançou o Nível ' || v_profile.level || '!');
      end if;
      if v_old_hp > 0 and v_profile.hp = 0 then
        insert into public.party_messages (party_id, user_id, username, kind, content)
        values (v_party.id, v_uid, 'Sistema', 'system', '⚠️ ' || v_profile.username || ' ficou Exausto (0 Estamina)!');
      end if;
      select * into v_party from public.parties where id = v_profile.party_id;
    end if;
  end if;

  return jsonb_build_object(
    'profile', to_jsonb(v_profile),
    'party', to_jsonb(v_party),
    'result', jsonb_build_object(
      'deltaXp', v_xp_gain,
      'deltaGold', v_gold_gain,
      'staminaLost', v_stam_loss,
      'bossDamage', v_boss_dmg,
      'isCritical', v_is_crit,
      'leveledUp', coalesce((v_prog->>'leveledUp')::boolean, false) or coalesce((v_claim_res->>'leveledUp')::boolean, false),
      'nextLevel', v_profile.level,
      'becameExhausted', (v_old_hp > 0 and v_profile.hp = 0),
      'dropLabel', v_drop_label,
      'bossDefeated', coalesce((v_boss_res->>'defeated')::boolean, false),
      'bossName', coalesce(v_boss_res->>'defeatedBossName', v_party.boss_name, ''),
      'nextBossName', v_party.boss_name
    )
  );
end;
$$;

revoke all on function public.log_study_entry(text, integer, boolean, integer) from public;
grant execute on function public.log_study_entry(text, integer, boolean, integer) to authenticated;



create or replace function public.cast_class_skill(p_skill_id text)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_profile public.profiles%rowtype;
  v_party public.parties%rowtype;
  v_now timestamptz := now();
  v_today_key text := public.internal_br_day_key(v_now);
  v_skill record;
  v_cls record;
  v_family text;
  v_hybrid_mult numeric := 1.0;
  v_skill_name text;
  v_mp_cost integer;
  v_gold_cost integer := 0;
  v_daily_limit integer := null;
  v_any_can_buff boolean := false;
  v_metrics jsonb;
  v_daily_casts jsonb;
  v_counts jsonb;
  v_used integer := 0;
  v_attrs jsonb;
  v_deck jsonb;
  v_str integer; v_int integer; v_con integer; v_per integer;
  v_posture jsonb;
  v_guard integer;
  v_crit_guar boolean;
  v_shadow integer;
  v_skill_level_scale numeric;
  v_skill_power_mult numeric;
  v_healer_heal_mult numeric;
  v_spec_assist_mult numeric := 1.0;
  v_exhaust_mult numeric;
  v_vuln_mult numeric;
  v_shadow_crit boolean;
  v_crit_chance numeric;
  v_crit_mult numeric;
  v_crit_overcap numeric;
  v_status_effects jsonb := '[]'::jsonb;
  v_party_effects jsonb := '[]'::jsonb;
  v_has_overcharge boolean := false;
  v_loot_lv_mult numeric;
  v_raw_dmg integer := 0;
  v_boss_dmg integer := 0;
  v_assist integer := 0;
  v_healed_hp integer := 0;
  v_gold_gain integer := 0;
  v_stam_loss integer := 0;
  v_stam_mult numeric := 1.0;
  v_dodged boolean := false;
  v_dodge_chance numeric := 0;
  v_armor_pen numeric := 0;
  v_group_heal integer := 0;
  v_group_mana integer := 0;
  v_applied_buff_key text := null;
  v_applied_buff_amt integer := 0;
  v_buff_bonus integer := 0;
  v_next_buff_val integer := 0;
  v_applied_buff_key2 text := null;
  v_applied_buff_amt2 integer := 0;
  v_next_buff_val2 integer := 0;
  v_buffs jsonb;
  v_hp integer;
  v_mp integer;
  v_gold integer;
  v_boss_attack integer := 12;
  v_boss_stage integer := 1;
  v_boss_arm integer := 0;
  v_boss_rm integer := 0;
  v_boss_vuln boolean := false;
  v_boss_weak boolean := false;
  v_any_needs_heal boolean := false;
  v_any_ally_needs_mana boolean := false;
  v_drop_roll numeric;
  v_drop_label text := null;
  v_stable jsonb;
  v_log_msg text := null;
  v_boss_res jsonb := '{}'::jsonb;
  v_claim_res jsonb := '{}'::jsonb;
  v_defeated_ids uuid[];
  v_applied_vuln boolean := false;
  v_applied_weak boolean := false;
  v_already_vuln boolean := false;
  v_apply_arm_shred integer := 0;
  v_apply_mr_shred integer := 0;
  v_apply_blind integer := 0;
  v_apply_paralyze boolean := false;
  v_apply_sta_aura boolean := false;
  v_has_paralyze_immunity boolean := false;
  v_effort_charges integer := 0;
  v_dmg_profile jsonb := null;
  v_fury_stacks integer := 0;
  v_fury_mult numeric := 1.0;
  v_prev_inst_id text;
  v_ally record;
  v_ally_metrics jsonb;
  v_ally_mp_rec integer;
  v_ally_mp_add integer;
  v_new_party_effects jsonb;
  v_cur_val integer;
  v_has_effect boolean;
begin
  if v_uid is null then raise exception 'UNAUTHENTICATED'; end if;
  perform set_config('habitquest.trusted_rpc', 'on', true);

  select * into v_profile from public.profiles where id = v_uid for update;
  if not found then raise exception 'PROFILE_NOT_FOUND'; end if;

  if v_profile.party_id is not null then
    select * into v_party from public.parties where id = v_profile.party_id for update;
    if found then
      v_boss_attack := v_party.boss_attack;
      v_boss_stage := coalesce(v_party.boss_stage, 1);
      v_boss_arm := coalesce(v_party.physical_armor, 0);
      v_boss_rm := coalesce(v_party.magic_resist, 0);
      v_boss_vuln := v_party.boss_vulnerable;
      v_boss_weak := v_party.boss_weakened;
      v_party_effects := case when jsonb_typeof(v_party.status_effects) = 'array' then v_party.status_effects else '[]'::jsonb end;
    end if;
  end if;

  select * into v_skill from public.game_skills where id = p_skill_id;
  if not found then raise exception 'UNKNOWN_SKILL'; end if;
  if v_skill.class_id <> v_profile.hero_class then raise exception 'SKILL_WRONG_CLASS'; end if;

  select * into v_cls from public.game_classes where id = v_profile.hero_class;
  v_family := coalesce(v_cls.family, public.internal_class_family(v_profile.hero_class));
  v_hybrid_mult := case when coalesce(v_cls.is_hybrid, false) then 0.90 else 1.0 end;
  v_skill_name := v_skill.name;
  v_daily_limit := v_skill.daily_limit;
  v_dmg_profile := v_skill.damage_profile;

  v_metrics := coalesce(v_profile.metrics, '{}'::jsonb);
  v_attrs := public.internal_total_attributes(v_profile.hero_class, v_profile.equipped, v_profile.allocated_stats, v_profile.buffs, v_metrics);
  v_deck := v_attrs->'deck';
  v_str := (v_attrs->>'str')::integer;
  v_int := (v_attrs->>'int')::integer;
  v_con := (v_attrs->>'con')::integer;
  v_per := (v_attrs->>'per')::integer;

  v_mp_cost := public.internal_effective_skill_mp_cost(v_skill.mp_cost, v_int);
  if v_profile.mp < v_mp_cost then
    raise exception 'NO_MP: Mana insuficiente!';
  end if;

  if coalesce(v_skill.gold_cost_scale, false) then
    v_gold_cost := least(60, 30 + floor(greatest(1, v_profile.level) * 0.6)::integer);
    if v_profile.gold < v_gold_cost then
      raise exception 'INSUFFICIENT_GOLD: Você precisa de % GP para conjurar %.', v_gold_cost, v_skill_name;
    end if;
  end if;

  v_daily_casts := coalesce(v_metrics->'dailySkillCasts', '{}'::jsonb);
  if coalesce(v_daily_casts->>'dayKey', '') = v_today_key then
    v_counts := coalesce(v_daily_casts->'counts', '{}'::jsonb);
  else
    v_counts := '{}'::jsonb;
  end if;

  if v_daily_limit is not null then
    v_used := coalesce((v_counts->>p_skill_id)::integer, 0);
    if v_used >= v_daily_limit then
      raise exception 'DAILY_SKILL_LIMIT: Limite diário desta habilidade atingido.';
    end if;
  end if;

  if p_skill_id = 'quick_breath' and v_profile.hp >= v_profile.max_hp then
    raise exception 'FULL_STAMINA: Sua Estamina já está cheia!';
  end if;

  if p_skill_id in ('guild_wall', 'iron_refuge', 'restoring_light', 'redemption_flame', 'rallying_hymn') then
    select exists (
      select 1 from public.profiles
      where (id = v_uid or (v_party.id is not null and party_id = v_party.id)) and hp < max_hp
    ) into v_any_needs_heal;
    if not v_any_needs_heal and p_skill_id in ('guild_wall', 'restoring_light') then
      raise exception 'PARTY_FULL_STAMINA: Toda a Guilda KTZ já está com a Estamina cheia!';
    end if;
  end if;

  if p_skill_id = 'ethereal_wave' and v_party.id is not null then
    select exists (
      select 1 from public.profiles where party_id = v_party.id and id <> v_uid and mp < max_mp
    ) into v_any_ally_needs_mana;
    if not v_any_ally_needs_mana then
      raise exception 'ALLIES_FULL_MANA: Todos os aliados da KTZ já estão com a Mana cheia!';
    end if;
  end if;

  if p_skill_id = 'curse_weakness' and v_boss_weak then
    raise exception 'BOSS_ALREADY_WEAKENED: O Boss já está Enfraquecido!';
  end if;

  if p_skill_id = 'thunder_chains' then
    select exists(select 1 from jsonb_array_elements(v_party_effects) e where e->>'id' = 'boss_paralyzed_immunity' and coalesce((e->>'stacks')::integer, 0) > 0) into v_has_paralyze_immunity;
    if v_has_paralyze_immunity then
      raise exception 'PARALYZE_IMMUNITY: O Boss está temporariamente imune à Paralisia!';
    end if;
  end if;

  if coalesce(v_metrics->>'effortChargesDayKey', '') = v_today_key then
    v_effort_charges := coalesce((v_metrics->>'effortCharges')::integer, 0);
  else
    v_effort_charges := 0;
  end if;

  v_buffs := coalesce(v_profile.buffs, '{"str":0,"int":0,"con":0,"per":0}'::jsonb);
  v_posture := coalesce(v_metrics->'postureState', '{"guardCharges":0,"critGuarantee":false,"shadowCharges":0}'::jsonb);
  v_guard := greatest(0, coalesce((v_posture->>'guardCharges')::integer, 0));
  v_crit_guar := coalesce((v_posture->>'critGuarantee')::boolean, false);
  v_shadow := greatest(0, coalesce((v_posture->>'shadowCharges')::integer, 0));

  v_status_effects := case when jsonb_typeof(v_metrics->'statusEffects') = 'array' then v_metrics->'statusEffects' else '[]'::jsonb end;
  if p_skill_id in ('arcane_bolt', 'arcane_lance') then
    select exists (
      select 1 from jsonb_array_elements(v_status_effects) elem where elem->>'id' = 'arcane_overcharge'
    ) into v_has_overcharge;
  end if;

  v_skill_level_scale := public.internal_skill_level_scale(v_profile.level);
  v_skill_power_mult := public.internal_int_skill_power_mult(v_int, v_profile.hero_class);
  v_healer_heal_mult := case when v_family = 'healer' then 1.15 else 1.0 end;
  v_spec_assist_mult := case when v_profile.hero_class in ('knight', 'herald', 'elementalist') then 1.2 else 1.0 end;
  v_exhaust_mult := case when v_profile.hp <= 0 and not v_crit_guar and not v_has_overcharge then 0.7 else 1.0 end;
  v_vuln_mult := case when v_boss_vuln then 1.2 else 1.0 end;
  v_crit_chance := public.internal_crit_chance(v_profile.hero_class, v_str, v_per, v_shadow, (v_deck->>'critChancePct')::numeric);
  v_crit_overcap := public.internal_crit_overcap_bonus(v_profile.hero_class, v_str, v_per, v_shadow, (v_deck->>'critChancePct')::numeric);
  if v_profile.hero_class = 'ranger' then v_crit_chance := least(0.65, v_crit_chance + 0.10); end if;
  v_shadow_crit := (not v_crit_guar) and (random()::numeric < v_crit_chance);
  v_crit_mult := case
    when v_crit_guar then (case when v_family = 'warrior' then 1.9 else 1.75 end)
    when v_shadow_crit then (case when v_family = 'warrior' then 1.65 else 1.5 end)
    else 1.0
  end;
  if v_crit_guar or v_shadow_crit then
    v_crit_mult := v_crit_mult + v_crit_overcap;
  end if;

  v_fury_stacks := least(3, greatest(0, coalesce((v_metrics->>'furyStacks')::integer, 0)));
  if v_profile.hero_class = 'berserker' and v_fury_stacks > 0 then
    v_fury_mult := 1.0 + v_fury_stacks * 0.05;
  end if;

  v_hp := v_profile.hp;
  v_mp := v_profile.mp - v_mp_cost;
  v_gold := v_profile.gold - v_gold_cost;
  v_stable := coalesce(v_profile.stable, '{"eggs":0,"potions":0,"pets":{}}'::jsonb);

  case p_skill_id
    -- TIER 0 & TIER 1
    when 'improvised_strike' then
      v_raw_dmg := greatest(1, round(((8 + v_str * 0.6 + v_int * 0.3) * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_stam_mult := 0.9;
    when 'quick_breath' then
      v_healed_hp := least(v_profile.max_hp - v_hp, round(((10 + v_con * 0.6) * v_skill_power_mult * v_healer_heal_mult)::numeric)::integer);
      v_hp := v_hp + v_healed_hp;
    when 'shield_bash' then
      v_raw_dmg := greatest(1, round(((12 + v_con * 1.05 + v_str * 0.45) * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_stam_mult := 0.5;
    when 'guild_wall' then
      v_group_heal := least(240, greatest(1, round(((16 + v_con * 1.0) * v_healer_heal_mult * v_skill_power_mult)::numeric)::integer));
      v_healed_hp := least(v_profile.max_hp - v_hp, v_group_heal); v_hp := v_hp + v_healed_hp;
      v_assist := round(((45 + v_con * 0.6) * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
      v_gold_gain := 12; v_gold := v_gold + v_gold_gain;
    when 'defensive_stance' then
      v_guard := 3;
    when 'guild_bastion' then
      v_buff_bonus := greatest(8, round((v_con * 0.15)::numeric)::integer);
      v_applied_buff_key := 'con';
      v_assist := round((50 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
      v_gold_gain := 12; v_gold := v_gold + v_gold_gain;
    when 'heavy_slash' then
      v_raw_dmg := greatest(1, round(((15 + v_str * 1.35 + v_con * 0.25) * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
    when 'sure_strike' then
      v_crit_guar := true;
    when 'guard_break' then
      v_raw_dmg := greatest(1, round(((10 + v_str * 0.85) * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_already_vuln := v_boss_vuln; v_applied_vuln := true;
      if not v_already_vuln then
        v_assist := round((45 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
        v_gold_gain := 12; v_gold := v_gold + v_gold_gain;
      end if;
    when 'war_cry' then
      v_buff_bonus := greatest(8, round((v_str * 0.15)::numeric)::integer);
      v_applied_buff_key := 'str';
      v_assist := round((50 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
      v_gold_gain := 12; v_gold := v_gold + v_gold_gain;
    when 'agile_dash' then
      v_raw_dmg := greatest(1, round(((12 + v_per * 1.2 + v_str * 0.25) * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_dodge_chance := 0.50;
    when 'opportunist_loot' then
      v_loot_lv_mult := 1.0 + least(0.6::numeric, greatest(0, v_profile.level - 1)::numeric * 0.015);
      v_gold_gain := least(80, greatest(1, round(((14 + v_per * 0.75) * v_loot_lv_mult * v_skill_power_mult * v_exhaust_mult)::numeric)::integer));
      v_gold := v_gold + v_gold_gain;
      v_assist := round((25 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
      v_drop_roll := public.internal_drop_chance(v_per, (v_deck->>'dropChancePct')::numeric);
      if random()::numeric <= v_drop_roll then
        if random() < 0.5 then v_drop_label := 'Ovo'; v_stable := jsonb_set(v_stable, '{eggs}', to_jsonb(coalesce((v_stable->>'eggs')::integer, 0) + 1), true);
        else v_drop_label := 'Poção de Chocar'; v_stable := jsonb_set(v_stable, '{potions}', to_jsonb(coalesce((v_stable->>'potions')::integer, 0) + 1), true); end if;
      end if;
    when 'shadow_steps' then
      v_shadow := 3;
    when 'mark_prey' then
      v_buff_bonus := greatest(8, round((v_per * 0.15)::numeric)::integer);
      v_applied_buff_key := 'per';
      v_assist := round((50 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
      v_gold_gain := 15; v_gold := v_gold + v_gold_gain;
    when 'arcane_bolt' then
      v_raw_dmg := greatest(1, round(((14 + v_int * 1.25 + v_per * 0.2) * v_skill_level_scale * v_skill_power_mult * (case when v_has_overcharge then 1.35 else 1.0 end) * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_stam_mult := 0.9;
    when 'arcane_overcharge' then
      select coalesce(jsonb_agg(elem), '[]'::jsonb) into v_status_effects from jsonb_array_elements(v_status_effects) elem where elem->>'id' <> 'arcane_overcharge';
      v_status_effects := v_status_effects || jsonb_build_array(jsonb_build_object('id', 'arcane_overcharge', 'stacks', 1, 'value', public.internal_arcane_overcharge_pct(v_int), 'expiresOn', 'consumed'));
      v_metrics := jsonb_set(v_metrics, '{statusEffects}', v_status_effects, true);
    when 'ethereal_wave' then
      v_group_mana := least(18, greatest(8, round((10 + v_int * 0.1)::numeric)::integer));
      v_assist := round(((50 + v_int * 0.4) * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
      v_gold_gain := 10; v_gold := v_gold + v_gold_gain;
    when 'curse_weakness' then
      v_applied_weak := true;
      v_assist := round((55 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
      v_gold_gain := 12; v_gold := v_gold + v_gold_gain;

    -- TIER 2 — ESPADACHIM
    when 'brutal_cleave' then
      v_raw_dmg := greatest(1, round(((19 + v_str * 1.55 + v_con * 0.2) * v_fury_mult * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
    when 'advanced_training_fury' then
      v_crit_guar := true;
      v_effort_charges := least(2, v_effort_charges + 1);
      v_metrics := jsonb_set(v_metrics, '{effortCharges}', to_jsonb(v_effort_charges), true);
      v_metrics := jsonb_set(v_metrics, '{effortChargesDayKey}', to_jsonb(v_today_key), true);
    when 'rend_flesh' then
      v_raw_dmg := greatest(1, round(((18 + v_str * 1.3) * v_fury_mult * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      if v_effort_charges >= 2 then
        v_effort_charges := v_effort_charges - 2;
        v_metrics := jsonb_set(v_metrics, '{effortCharges}', to_jsonb(v_effort_charges), true);
      else
        v_dmg_profile := '{"physical":1.0}'::jsonb;
      end if;
      v_assist := round((45 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
    when 'carnage_howl' then
      v_buff_bonus := greatest(10, round((v_str * 0.18)::numeric)::integer);
      v_applied_buff_key := 'str';
      v_assist := round((55 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
      v_gold_gain := 12; v_gold := v_gold + v_gold_gain;
    when 'steel_charge' then
      v_raw_dmg := greatest(1, round(((16 + v_str * 1.1 + v_con * 0.65) * v_hybrid_mult * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_stam_mult := 0.6;
    when 'iron_discipline' then
      v_crit_guar := true;
      v_guard := greatest(v_guard, 2);
    when 'shatter_armor' then
      v_raw_dmg := greatest(1, round(((13 + v_str * 0.85 + v_con * 0.45) * v_hybrid_mult * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_apply_arm_shred := 35;
      v_already_vuln := v_boss_vuln; v_applied_vuln := true;
      v_assist := round((65 * v_skill_level_scale * v_skill_power_mult * v_spec_assist_mult)::numeric)::integer;
      v_gold_gain := 12; v_gold := v_gold + v_gold_gain;
    when 'war_banner' then
      v_buff_bonus := least(9, greatest(6, round((6 + (v_str + v_con) * 0.03)::numeric)::integer));
      v_applied_buff_key := 'str'; v_applied_buff_key2 := 'con';
      v_assist := round((60 * v_skill_level_scale * v_skill_power_mult * v_spec_assist_mult)::numeric)::integer;
      v_gold_gain := 12; v_gold := v_gold + v_gold_gain;
    when 'runic_slash' then
      v_raw_dmg := greatest(1, round(((16 + v_str * 1.05 + v_int * 0.75) * v_hybrid_mult * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_stam_mult := 0.9;
    when 'blade_of_discipline' then
      v_crit_guar := true;
    when 'rupture_seal' then
      v_raw_dmg := greatest(1, round(((14 + v_str * 0.8 + v_int * 0.65) * v_hybrid_mult * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_apply_mr_shred := 35;
      v_assist := round((55 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
      v_gold_gain := 12; v_gold := v_gold + v_gold_gain;
    when 'song_of_blades' then
      v_buff_bonus := least(9, greatest(6, round((6 + v_str * 0.05)::numeric)::integer));
      v_applied_buff_key := 'str';
      v_assist := round((55 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
      v_gold_gain := 12; v_gold := v_gold + v_gold_gain;

    -- TIER 2 — ESCUDEIRO
    when 'bulwark_impact' then
      v_raw_dmg := greatest(1, round(((15 + v_con * 1.25 + v_str * 0.45) * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_stam_mult := 0.4;
      v_assist := round((35 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
    when 'unyielding_aegis' then
      v_guard := 3;
      v_healed_hp := least(v_profile.max_hp - v_hp, 8); v_hp := v_hp + v_healed_hp;
    when 'iron_refuge' then
      v_group_heal := least(280, greatest(1, round(((22 + v_con * 1.2) * v_healer_heal_mult * v_skill_power_mult)::numeric)::integer));
      v_healed_hp := least(v_profile.max_hp - v_hp, v_group_heal); v_hp := v_hp + v_healed_hp;
      v_assist := round(((55 + v_con * 0.65) * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
      v_gold_gain := 12; v_gold := v_gold + v_gold_gain;
    when 'ktz_fortress' then
      v_buff_bonus := greatest(10, round((v_con * 0.18)::numeric)::integer);
      v_applied_buff_key := 'con';
      v_assist := round((60 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
      v_gold_gain := 12; v_gold := v_gold + v_gold_gain;
    when 'luminous_judgment' then
      v_raw_dmg := greatest(1, round(((14 + v_con * 0.95 + v_int * 0.85) * v_hybrid_mult * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_stam_mult := 0.55;
    when 'light_meditation' then
      v_guard := greatest(v_guard, 1);
    when 'restoring_light' then
      v_group_heal := least(300, greatest(1, round(((28 + v_con * 1.15 + v_int * 0.65) * v_hybrid_mult * v_healer_heal_mult * v_skill_power_mult)::numeric)::integer));
      v_healed_hp := least(v_profile.max_hp - v_hp, v_group_heal); v_hp := v_hp + v_healed_hp;
      v_assist := round(((65 + v_con * 0.65) * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
      v_gold_gain := 12; v_gold := v_gold + v_gold_gain;
    when 'guild_sanctuary' then
      v_buff_bonus := least(9, greatest(6, round((6 + v_con * 0.05)::numeric)::integer));
      v_applied_buff_key := 'con';
      v_group_mana := 8;
      v_assist := round((60 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
      v_gold_gain := 12; v_gold := v_gold + v_gold_gain;
    when 'verdict_hammer' then
      v_raw_dmg := greatest(1, round(((15 + v_con * 0.95 + v_str * 0.75) * v_hybrid_mult * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_stam_mult := 0.55;
    when 'anvil_vow' then
      v_crit_guar := true; v_guard := greatest(v_guard, 2);
    when 'redemption_flame' then
      v_group_heal := least(260, greatest(1, round(((20 + v_con * 1.0) * v_hybrid_mult * v_healer_heal_mult * v_skill_power_mult)::numeric)::integer));
      v_healed_hp := least(v_profile.max_hp - v_hp, v_group_heal); v_hp := v_hp + v_healed_hp;
      v_assist := round(((55 + v_con * 0.55) * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
      v_gold_gain := 12; v_gold := v_gold + v_gold_gain;
    when 'templar_oath' then
      v_buff_bonus := least(9, greatest(6, round((6 + v_con * 0.05)::numeric)::integer));
      v_applied_buff_key := 'con'; v_apply_sta_aura := true;
      v_assist := round((60 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
      v_gold_gain := 12; v_gold := v_gold + v_gold_gain;
    when 'impact_chord' then
      v_raw_dmg := greatest(1, round(((14 + v_con * 0.95 + v_per * 0.7) * v_hybrid_mult * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_stam_mult := 0.55;
    when 'discipline_march' then
      v_guard := 3;
    when 'rallying_hymn' then
      v_group_heal := least(250, greatest(1, round(((18 + v_con * 0.95) * v_hybrid_mult * v_healer_heal_mult * v_skill_power_mult)::numeric)::integer));
      v_healed_hp := least(v_profile.max_hp - v_hp, v_group_heal); v_hp := v_hp + v_healed_hp;
      v_gold_gain := least(30, round((8 + v_per * 0.25)::numeric)::integer); v_gold := v_gold + v_gold_gain;
      v_assist := round(((55 + v_con * 0.55) * v_skill_level_scale * v_skill_power_mult * v_spec_assist_mult)::numeric)::integer;
    when 'victory_symphony' then
      v_buff_bonus := least(9, greatest(6, round((6 + (v_con + v_per) * 0.03)::numeric)::integer));
      v_applied_buff_key := 'con'; v_applied_buff_key2 := 'per';
      v_already_vuln := v_boss_vuln; v_applied_vuln := true;
      v_assist := round((65 * v_skill_level_scale * v_skill_power_mult * v_spec_assist_mult)::numeric)::integer;
      v_gold_gain := 12; v_gold := v_gold + v_gold_gain;

    -- TIER 2 — BATEDOR
    when 'shadow_cut' then
      v_raw_dmg := greatest(1, round(((16 + v_per * 1.45 + v_str * 0.35) * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_dodge_chance := 0.60;
    when 'cloak_of_shadows' then
      v_shadow := 3;
    when 'poisoned_blade' then
      v_raw_dmg := greatest(1, round(((15 + v_per * 1.25) * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      if v_effort_charges >= 2 then
        v_effort_charges := v_effort_charges - 2;
        v_metrics := jsonb_set(v_metrics, '{effortCharges}', to_jsonb(v_effort_charges), true);
      else
        v_dmg_profile := '{"physical":1.0}'::jsonb;
      end if;
      v_apply_blind := 25;
      v_gold_gain := 12; v_gold := v_gold + v_gold_gain;
      v_assist := round((45 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
    when 'shadow_signal' then
      v_buff_bonus := greatest(10, round((v_per * 0.18)::numeric)::integer);
      v_applied_buff_key := 'per';
      v_assist := round((55 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
      v_gold_gain := 15; v_gold := v_gold + v_gold_gain;
    when 'piercing_shot' then
      v_raw_dmg := greatest(1, round(((15 + v_per * 1.25 + v_str * 0.65) * v_hybrid_mult * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_armor_pen := 0.25; v_stam_mult := 0.7;
    when 'hunters_focus' then
      v_shadow := greatest(v_shadow, 2);
    when 'shieldbreaker_arrow' then
      v_raw_dmg := greatest(1, round(((12 + v_per * 0.9 + v_str * 0.45) * v_hybrid_mult * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_apply_arm_shred := 35;
      v_gold_gain := 15; v_gold := v_gold + v_gold_gain;
      v_assist := round((55 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
    when 'target_locked' then
      v_buff_bonus := least(9, greatest(6, round((6 + (v_per + v_str) * 0.03)::numeric)::integer));
      v_applied_buff_key := 'per'; v_applied_buff_key2 := 'str';
      v_already_vuln := v_boss_vuln; v_applied_vuln := true;
      v_assist := round((60 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
      v_gold_gain := 15; v_gold := v_gold + v_gold_gain;
    when 'mamonite_strike' then
      v_raw_dmg := greatest(1, round(((12 + v_per * 1.25 + v_str * 0.25) * 1.38 * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_dodge_chance := 0.38;
    when 'smugglers_route' then
      v_shadow := 3;
    when 'legendary_loot' then
      v_loot_lv_mult := 1.0 + least(0.65::numeric, greatest(0, v_profile.level - 1)::numeric * 0.015);
      v_gold_gain := least(90, greatest(1, round(((18 + v_per * 0.85) * v_loot_lv_mult * v_skill_power_mult * v_exhaust_mult)::numeric)::integer));
      v_gold := v_gold + v_gold_gain;
      v_assist := round((30 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
      v_drop_roll := public.internal_drop_chance(v_per, (v_deck->>'dropChancePct')::numeric);
      if random()::numeric <= v_drop_roll then
        if random() < 0.5 then v_drop_label := 'Ovo'; v_stable := jsonb_set(v_stable, '{eggs}', to_jsonb(coalesce((v_stable->>'eggs')::integer, 0) + 1), true);
        else v_drop_label := 'Poção de Chocar'; v_stable := jsonb_set(v_stable, '{potions}', to_jsonb(coalesce((v_stable->>'potions')::integer, 0) + 1), true); end if;
      end if;
      if random() < 0.25 then
        v_metrics := jsonb_set(v_metrics, '{fragments}', to_jsonb(coalesce((v_metrics->>'fragments')::integer, 0) + 2), true);
      end if;
    when 'shared_treasure' then
      v_buff_bonus := greatest(10, round((v_per * 0.18)::numeric)::integer);
      v_applied_buff_key := 'per';
      v_assist := round((55 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
      v_gold_gain := 15; v_gold := v_gold + v_gold_gain;

    -- TIER 2 — NOVIÇO ARCANO
    when 'arcane_lance' then
      v_raw_dmg := greatest(1, round(((17 + v_int * 1.5 + v_per * 0.2) * 1.10 * v_skill_level_scale * v_skill_power_mult * (case when v_has_overcharge then 1.45 else 1.0 end) * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_stam_mult := 0.9;
    when 'supreme_overcharge' then
      select coalesce(jsonb_agg(elem), '[]'::jsonb) into v_status_effects from jsonb_array_elements(v_status_effects) elem where elem->>'id' <> 'arcane_overcharge';
      v_status_effects := v_status_effects || jsonb_build_array(jsonb_build_object('id', 'arcane_overcharge', 'stacks', 1, 'value', least(60, public.internal_arcane_overcharge_pct(v_int) + 10), 'expiresOn', 'consumed'));
      v_metrics := jsonb_set(v_metrics, '{statusEffects}', v_status_effects, true);
    when 'ethereal_collapse' then
      v_raw_dmg := greatest(1, round(((16 + v_int * 1.35) * 1.10 * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      if v_effort_charges >= 2 then
        v_effort_charges := v_effort_charges - 2;
        v_metrics := jsonb_set(v_metrics, '{effortCharges}', to_jsonb(v_effort_charges), true);
      else
        v_dmg_profile := '{"magic":1.0}'::jsonb;
      end if;
      v_apply_mr_shred := 35;
      v_assist := round((50 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
    when 'power_trance' then
      v_shadow := greatest(v_shadow, 3);
    when 'elemental_storm' then
      v_raw_dmg := greatest(1, round(((16 + v_int * 1.35 + v_per * 0.2) * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_stam_mult := 0.85;
    when 'elemental_attunement' then
      select coalesce(jsonb_agg(elem), '[]'::jsonb) into v_status_effects from jsonb_array_elements(v_status_effects) elem where elem->>'id' <> 'arcane_overcharge';
      v_status_effects := v_status_effects || jsonb_build_array(jsonb_build_object('id', 'arcane_overcharge', 'stacks', 1, 'value', 30, 'expiresOn', 'consumed'));
      v_metrics := jsonb_set(v_metrics, '{statusEffects}', v_status_effects, true);
      v_apply_blind := 30;
      v_assist := round((45 * v_skill_level_scale * v_skill_power_mult * v_spec_assist_mult)::numeric)::integer;
    when 'thunder_chains' then
      v_apply_paralyze := true;
      v_group_mana := 10;
      v_assist := round(((65 + v_int * 0.4) * v_skill_level_scale * v_skill_power_mult * v_spec_assist_mult)::numeric)::integer;
      v_gold_gain := 10; v_gold := v_gold + v_gold_gain;
    when 'frost_plague' then
      v_applied_weak := true; v_apply_mr_shred := 35;
      v_assist := round((65 * v_skill_level_scale * v_skill_power_mult * v_spec_assist_mult)::numeric)::integer;
      v_gold_gain := 12; v_gold := v_gold + v_gold_gain;
    when 'arcane_thunder_strike' then
      v_raw_dmg := greatest(1, round(((16 + v_int * 1.05 + v_str * 0.75) * v_hybrid_mult * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_stam_mult := 0.75;
    when 'battle_enchantment' then
      v_guard := 3;
    when 'war_siphon' then
      v_raw_dmg := greatest(1, round(((14 + v_int * 0.9 + v_str * 0.65) * v_hybrid_mult * v_skill_level_scale * v_skill_power_mult * v_exhaust_mult * v_vuln_mult * v_crit_mult)::numeric)::integer);
      v_healed_hp := least(v_profile.max_hp - v_hp, greatest(8, round((v_profile.max_hp * 0.12)::numeric)::integer));
      v_hp := v_hp + v_healed_hp;
      v_assist := round((40 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
    when 'battle_rupture' then
      v_apply_arm_shred := 20; v_apply_mr_shred := 20;
      v_assist := round((60 * v_skill_level_scale * v_skill_power_mult)::numeric)::integer;
      v_gold_gain := 12; v_gold := v_gold + v_gold_gain;
  end case;

  -- Aplica Buffs de Grupo (com suporte a Buff Duplo & correção BUFF_MAXED)
  if v_applied_buff_key is not null then
    v_next_buff_val := least(25, coalesce((v_buffs->>v_applied_buff_key)::integer, 0) + v_buff_bonus);
    v_applied_buff_amt := v_next_buff_val - coalesce((v_buffs->>v_applied_buff_key)::integer, 0);
    v_any_can_buff := v_applied_buff_amt > 0;
    if v_applied_buff_key2 is not null then
      v_next_buff_val2 := least(25, coalesce((v_buffs->>v_applied_buff_key2)::integer, 0) + v_buff_bonus);
      v_applied_buff_amt2 := v_next_buff_val2 - coalesce((v_buffs->>v_applied_buff_key2)::integer, 0);
      v_any_can_buff := v_any_can_buff or (v_applied_buff_amt2 > 0);
    end if;
    if not v_any_can_buff and v_party.id is not null then
      select exists (
        select 1 from public.profiles
        where party_id = v_party.id and id <> v_uid
          and (coalesce((buffs->>v_applied_buff_key)::integer, 0) < 25
               or (v_applied_buff_key2 is not null and coalesce((buffs->>v_applied_buff_key2)::integer, 0) < 25))
      ) into v_any_can_buff;
    end if;
    if not v_any_can_buff and not v_applied_vuln and not v_apply_sta_aura and v_group_mana = 0 then
      raise exception 'BUFF_MAXED';
    end if;
    v_buffs := jsonb_set(v_buffs, ARRAY[v_applied_buff_key], to_jsonb(v_next_buff_val), true);
    if v_applied_buff_key2 is not null then
      v_buffs := jsonb_set(v_buffs, ARRAY[v_applied_buff_key2], to_jsonb(v_next_buff_val2), true);
    end if;
    if v_applied_buff_amt <= 0 then v_applied_buff_amt := v_buff_bonus; end if;
  end if;

  -- Aplica Dano (ARM / RM / Dano Verdadeiro) & Contra-ataque
  if v_raw_dmg > 0 then
    v_boss_dmg := public.internal_apply_damage_profile(v_raw_dmg, v_dmg_profile, v_boss_arm, v_boss_rm, v_party_effects, v_armor_pen);
    v_boss_dmg := greatest(1, round((v_boss_dmg * (1.0 + ((v_deck->>'skillDamagePct')::numeric + (v_deck->>'bossDamagePct')::numeric) / 100.0))::numeric)::integer);
    v_shadow := greatest(0, v_shadow - 1);
    v_crit_guar := false;
    if v_has_overcharge then
      select coalesce(jsonb_agg(elem), '[]'::jsonb) into v_status_effects from jsonb_array_elements(v_status_effects) elem where elem->>'id' <> 'arcane_overcharge';
      v_metrics := jsonb_set(v_metrics, '{statusEffects}', v_status_effects, true);
    end if;
    if v_dodge_chance > 0 and random() < v_dodge_chance then
      v_dodged := true;
    elsif v_skill.kind = 'damage' then
      v_stam_loss := public.internal_compute_stamina_loss(
        v_boss_attack, v_boss_stage, v_con, v_profile.hero_class,
        v_boss_weak, v_guard, v_shadow, v_stam_mult,
        greatest(0.7::numeric, 1.0 - (v_deck->>'staminaMitigationPct')::numeric / 100.0),
        v_party_effects
      );
      v_hp := greatest(0, v_hp - v_stam_loss);
    end if;
  end if;

  if v_stam_loss > 0 then v_guard := greatest(0, v_guard - 1); end if;
  if v_assist > 0 and coalesce((v_deck->>'assistPct')::numeric, 0) > 0 then
    v_assist := round((v_assist * (1.0 + (v_deck->>'assistPct')::numeric / 100.0))::numeric)::integer;
  end if;

  -- Avança objetivos de Provação da Classe
  if v_family = 'warrior' then
    v_metrics := public.internal_advance_class_trial(v_metrics, 'warrior_skills', 1);
    if p_skill_id in ('heavy_slash', 'sure_strike') then v_metrics := public.internal_advance_class_trial(v_metrics, 'warrior_dps_skills', 1); end if;
    if p_skill_id in ('guard_break', 'war_cry') then v_metrics := public.internal_advance_class_trial(v_metrics, 'warrior_group_skills', 1); end if;
  elsif v_family = 'healer' then
    v_metrics := public.internal_advance_class_trial(v_metrics, 'healer_skills', 1);
    if p_skill_id = 'shield_bash' then v_metrics := public.internal_advance_class_trial(v_metrics, 'shield_bash_casts', 1); end if;
    if p_skill_id = 'guild_bastion' then v_metrics := public.internal_advance_class_trial(v_metrics, 'guild_bastion_casts', 1); end if;
  elsif v_family = 'rogue' then
    if p_skill_id = 'agile_dash' then v_metrics := public.internal_advance_class_trial(v_metrics, 'agile_dash_casts', 1); end if;
    if p_skill_id = 'mark_prey' then v_metrics := public.internal_advance_class_trial(v_metrics, 'mark_prey_casts', 1); end if;
    if p_skill_id = 'opportunist_loot' then v_metrics := public.internal_advance_class_trial(v_metrics, 'pilfer_casts', 1); end if;
  elsif v_family = 'wizard' then
    v_metrics := public.internal_advance_class_trial(v_metrics, 'wizard_skills', 1);
  end if;
  if v_gold_gain > 0 then
    v_metrics := public.internal_advance_class_trial(v_metrics, 'gold_earned', v_gold_gain);
    v_metrics := jsonb_set(v_metrics, '{totalGoldEarned}', to_jsonb(coalesce((v_metrics->>'totalGoldEarned')::integer, 0) + v_gold_gain), true);
  end if;

  if v_daily_limit is not null then
    v_counts := jsonb_set(v_counts, ARRAY[p_skill_id], to_jsonb(v_used + 1), true);
    v_metrics := jsonb_set(v_metrics, '{dailySkillCasts}', jsonb_build_object('dayKey', v_today_key, 'counts', v_counts), true);
  end if;
  v_metrics := jsonb_set(v_metrics, '{postureState}', jsonb_build_object('guardCharges', v_guard, 'critGuarantee', v_crit_guar, 'shadowCharges', v_shadow), true);

  if v_party.id is not null and v_boss_dmg > 0 then
    v_metrics := jsonb_set(v_metrics, '{totalBossDamage}', to_jsonb(coalesce((v_metrics->>'totalBossDamage')::integer, 0) + v_boss_dmg), true);
  end if;
  if v_party.id is not null and (v_boss_dmg > 0 or v_assist > 0) then
    v_prev_inst_id := coalesce(v_metrics->>'currentBossInstanceId', '');
    v_metrics := jsonb_set(v_metrics, '{currentBossStage}', to_jsonb(v_party.boss_stage), true);
    v_metrics := jsonb_set(v_metrics, '{currentBossInstanceId}', to_jsonb(v_party.boss_instance_id::text), true);
    v_metrics := jsonb_set(v_metrics, '{currentBossDamage}', to_jsonb(
      (case when v_prev_inst_id = v_party.boss_instance_id::text then coalesce((v_metrics->>'currentBossDamage')::integer, 0) else 0 end) + v_boss_dmg
    ), true);
    v_metrics := jsonb_set(v_metrics, '{currentBossAssist}', to_jsonb(
      (case when v_prev_inst_id = v_party.boss_instance_id::text then coalesce((v_metrics->>'currentBossAssist')::integer, 0) else 0 end) + v_assist
    ), true);
  end if;

  update public.profiles
  set hp = v_hp, mp = v_mp, gold = v_gold, buffs = v_buffs, stable = v_stable, metrics = v_metrics
  where id = v_uid
  returning * into v_profile;

  if v_party.id is not null then
    -- Atualiza parties.status_effects (Highest Value Rule)
    v_new_party_effects := v_party_effects;
    if v_apply_arm_shred > 0 then
      select coalesce(max((e->>'value')::integer), 0) into v_cur_val from jsonb_array_elements(v_new_party_effects) e where e->>'id' = 'armor_shred';
      if v_apply_arm_shred > v_cur_val then
        select coalesce(jsonb_agg(e), '[]'::jsonb) into v_new_party_effects from jsonb_array_elements(v_new_party_effects) e where e->>'id' <> 'armor_shred';
        v_new_party_effects := v_new_party_effects || jsonb_build_array(jsonb_build_object('id', 'armor_shred', 'value', v_apply_arm_shred, 'expiresOn', 'boss_change'));
      end if;
    end if;
    if v_apply_mr_shred > 0 then
      select coalesce(max((e->>'value')::integer), 0) into v_cur_val from jsonb_array_elements(v_new_party_effects) e where e->>'id' = 'mr_shred';
      if v_apply_mr_shred > v_cur_val then
        select coalesce(jsonb_agg(e), '[]'::jsonb) into v_new_party_effects from jsonb_array_elements(v_new_party_effects) e where e->>'id' <> 'mr_shred';
        v_new_party_effects := v_new_party_effects || jsonb_build_array(jsonb_build_object('id', 'mr_shred', 'value', v_apply_mr_shred, 'expiresOn', 'boss_change'));
      end if;
    end if;
    if v_apply_blind > 0 then
      select coalesce(max((e->>'value')::integer), 0) into v_cur_val from jsonb_array_elements(v_new_party_effects) e where e->>'id' = 'boss_blinded';
      if v_apply_blind > v_cur_val then
        select coalesce(jsonb_agg(e), '[]'::jsonb) into v_new_party_effects from jsonb_array_elements(v_new_party_effects) e where e->>'id' <> 'boss_blinded';
        v_new_party_effects := v_new_party_effects || jsonb_build_array(jsonb_build_object('id', 'boss_blinded', 'value', v_apply_blind, 'expiresOn', 'boss_change'));
      end if;
    end if;
    if v_apply_paralyze then
      select coalesce(jsonb_agg(e), '[]'::jsonb) into v_new_party_effects from jsonb_array_elements(v_new_party_effects) e where e->>'id' <> 'boss_paralyzed';
      v_new_party_effects := v_new_party_effects || jsonb_build_array(jsonb_build_object('id', 'boss_paralyzed', 'stacks', 3, 'expiresOn', 'consumed'));
    end if;
    if v_apply_sta_aura then
      select exists(select 1 from jsonb_array_elements(v_new_party_effects) e where e->>'id' = 'party_sta_aura') into v_has_effect;
      if not v_has_effect then
        v_new_party_effects := v_new_party_effects || jsonb_build_array(jsonb_build_object('id', 'party_sta_aura', 'value', 15, 'expiresOn', 'boss_change'));
      end if;
    end if;

    if v_new_party_effects is distinct from v_party_effects or (v_applied_vuln and not v_already_vuln) or v_applied_weak then
      update public.parties
      set
        status_effects = v_new_party_effects,
        boss_vulnerable = boss_vulnerable or (v_applied_vuln and not v_already_vuln),
        boss_weakened = boss_weakened or v_applied_weak
      where id = v_party.id
      returning * into v_party;
    end if;

    if v_group_heal > 0 then
      update public.profiles set hp = least(max_hp, hp + v_group_heal) where party_id = v_party.id and id <> v_uid;
    end if;

    if v_group_mana > 0 then
      for v_ally in select id, mp, max_mp, metrics from public.profiles where party_id = v_party.id and id <> v_uid for update
      loop
        v_ally_metrics := coalesce(v_ally.metrics, '{}'::jsonb);
        if coalesce(v_ally_metrics->>'dailyAllyMpDayKey', '') = v_today_key then
          v_ally_mp_rec := coalesce((v_ally_metrics->>'dailyAllyMpReceived')::integer, 0);
        else
          v_ally_mp_rec := 0;
        end if;
        v_ally_mp_add := least(v_group_mana, greatest(0, 24 - v_ally_mp_rec));
        if v_ally_mp_add > 0 then
          v_ally_metrics := jsonb_set(v_ally_metrics, '{dailyAllyMpReceived}', to_jsonb(v_ally_mp_rec + v_ally_mp_add), true);
          v_ally_metrics := jsonb_set(v_ally_metrics, '{dailyAllyMpDayKey}', to_jsonb(v_today_key), true);
          update public.profiles set mp = least(v_ally.max_mp, v_ally.mp + v_ally_mp_add), metrics = v_ally_metrics where id = v_ally.id;
        end if;
      end loop;
    end if;

    if v_applied_buff_key is not null then
      update public.profiles
      set buffs = jsonb_set(
        case when v_applied_buff_key2 is not null then
          jsonb_set(coalesce(buffs, '{"str":0,"int":0,"con":0,"per":0}'::jsonb), ARRAY[v_applied_buff_key2], to_jsonb(least(25, coalesce((buffs->>v_applied_buff_key2)::integer, 0) + v_buff_bonus)), true)
        else coalesce(buffs, '{"str":0,"int":0,"con":0,"per":0}'::jsonb) end,
        ARRAY[v_applied_buff_key],
        to_jsonb(least(25, coalesce((buffs->>v_applied_buff_key)::integer, 0) + v_buff_bonus)),
        true
      )
      where party_id = v_party.id and id <> v_uid;
    end if;

    v_log_msg := '✨ ' || v_profile.username || ' usou ' || v_skill_name || '.';
    if v_group_heal > 0 then
      v_log_msg := '🤝 ' || v_profile.username || ' lançou ' || v_skill_name || ' (+' || v_group_heal || ' STA para toda a KTZ)!';
    elsif v_group_mana > 0 and v_applied_buff_key is null and not v_apply_paralyze then
      v_log_msg := '🤝 ' || v_profile.username || ' lançou ' || v_skill_name || ' (+' || v_group_mana || ' MP para os aliados)!';
    elsif v_applied_buff_key is not null then
      v_log_msg := '🤝 ' || v_profile.username || ' lançou ' || v_skill_name || ' (+' || v_applied_buff_amt || ' ' || upper(v_applied_buff_key) || ' para toda a KTZ)!';
    elsif v_apply_paralyze then
      v_log_msg := '⚡ ' || v_profile.username || ' lançou ' || v_skill_name || ' (Boss Paralisado por 3 ações + ' || v_group_mana || ' MP)!';
    elsif v_apply_arm_shred > 0 or v_apply_mr_shred > 0 then
      v_log_msg := '💥 ' || v_profile.username || ' lançou ' || v_skill_name || ' (Defesas do Boss quebradas)!';
    elsif v_applied_vuln and not v_already_vuln then
      v_log_msg := '🤝 ' || v_profile.username || ' usou ' || v_skill_name || ' (Boss Vulnerável: +20% dano)!';
    elsif v_applied_weak then
      v_log_msg := '🤝 ' || v_profile.username || ' lançou ' || v_skill_name || ' (Boss Enfraquecido: -25% ataque)!';
    end if;

    insert into public.party_messages (party_id, user_id, username, kind, content)
    values (v_party.id, v_uid, 'Sistema', 'system', v_log_msg);

    if v_drop_label is not null then
      insert into public.party_messages (party_id, user_id, username, kind, content)
      values (v_party.id, v_uid, 'Sistema', 'system', '🎁 ' || v_profile.username || ' encontrou ' || v_drop_label || ' usando ' || v_skill_name || '!');
    end if;

    if v_boss_dmg > 0 or v_assist > 0 then
      v_boss_res := public.internal_apply_boss_damage(v_party.id, v_uid, v_profile.username, v_boss_dmg, v_assist, v_skill_name);
      if coalesce((v_boss_res->>'defeated')::boolean, false) then
        select array_agg(val::uuid) into v_defeated_ids from jsonb_array_elements_text(v_boss_res->'defeatIds') val;
        v_claim_res := public.internal_claim_boss_defeats_for_user(v_uid, v_defeated_ids, true);
        select * into v_profile from public.profiles where id = v_uid;
      end if;
    end if;

    select * into v_party from public.parties where id = v_party.id;
  end if;

  return jsonb_build_object(
    'profile', to_jsonb(v_profile),
    'party', to_jsonb(v_party),
    'result', jsonb_build_object(
      'skillName', v_skill_name,
      'bossDamage', v_boss_dmg,
      'assistPoints', v_assist,
      'healedHp', v_healed_hp,
      'gainedGold', v_gold_gain,
      'staminaLost', v_stam_loss,
      'dodged', v_dodged,
      'groupHealAmount', v_group_heal,
      'groupManaAmount', v_group_mana,
      'groupBuffStat', v_applied_buff_key,
      'groupBuffAmount', v_applied_buff_amt,
      'appliedBossVulnerable', (v_applied_vuln and not v_already_vuln),
      'appliedBossWeakened', v_applied_weak,
      'dropLabel', v_drop_label,
      'bossDefeated', coalesce((v_boss_res->>'defeated')::boolean, false),
      'bossName', coalesce(v_boss_res->>'defeatedBossName', v_party.boss_name, ''),
      'nextBossName', v_party.boss_name,
      'leveledUp', coalesce((v_claim_res->>'leveledUp')::boolean, false),
      'nextLevel', v_profile.level
    )
  );
end;
$$;

revoke all on function public.cast_class_skill(text) from public;
grant execute on function public.cast_class_skill(text) to authenticated;


-- -----------------------------------------------------------------------------
-- 9. Versão Mínima do App: v3.2.0
-- -----------------------------------------------------------------------------

create or replace function public.enforce_min_app_version()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  req_headers json;
  client_info text;
  expected_info text;
  v_client_ver integer[];
  v_expected_ver integer[];
begin
  -- Só bloqueia requisições vindas de usuários logados via API (auth.role() = 'authenticated');
  -- nunca bloqueia SQL manual no Dashboard do Supabase.
  if coalesce(auth.role(), '') <> 'authenticated' then
    return new;
  end if;

  select min_client_info
    into expected_info
    from public.app_config
   where id = 'global';

  if expected_info is null then
    return new;
  end if;

  req_headers := coalesce(nullif(current_setting('request.headers', true), ''), '{}')::json;
  client_info := coalesce(req_headers->>'x-client-info', '');

  v_expected_ver := public.internal_parse_app_semver(expected_info);
  v_client_ver := public.internal_parse_app_semver(client_info);

  if v_expected_ver is not null then
    if v_client_ver is null or v_client_ver < v_expected_ver then
      raise exception 'APP_OUTDATED: Versão desatualizada (%). Recarregue a página para atualizar para % ou superior.', client_info, expected_info;
    end if;
  elsif not (expected_info = any(string_to_array(replace(client_info, ',', ' '), ' '))) then
    raise exception 'APP_OUTDATED: Versão desatualizada (%). Recarregue a página para atualizar para %.', client_info, expected_info;
  end if;

  return new;
end;
$$;


commit;
