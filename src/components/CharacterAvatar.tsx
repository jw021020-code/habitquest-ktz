'use client';

import React, { useEffect, useMemo, useRef, useState } from 'react';
import {
  CharacterAppearance,
  EquippedGear,
  getAppearanceSpritePath,
  getEquipmentById,
  getEquipmentSpriteOffset,
  getEquipmentSpritePath,
} from '@/lib/game/items';
import { getPetSpritePath } from '@/lib/game/pets';

export type AvatarSize = 'sm' | 'md' | 'lg' | 'stage' | 'showcase';
export type AvatarVariant = 'diorama' | 'portrait';

export interface AvatarCharacterData {
  appearance: CharacterAppearance;
  equipped: EquippedGear;
  costume?: EquippedGear;
  useCostume?: boolean;
  name?: string;
}

interface CharacterAvatarProps extends AvatarCharacterData {
  petId?: string;
  size?: AvatarSize;
  variant?: AvatarVariant;
  spouse?: AvatarCharacterData | null;
  showPet?: boolean;
  className?: string;
}

interface CharacterSpriteStackProps {
  appearance: CharacterAppearance;
  equipped: EquippedGear;
  costume?: EquippedGear;
  useCostume?: boolean;
  flipX?: boolean;
  className?: string;
  style?: React.CSSProperties;
}

const STAGE_W = 240;

const DIORAMA_WIDTH: Record<AvatarSize, number> = {
  sm: 120,
  md: 160,
  lg: 240,
  stage: 320,
  showcase: 400,
};

const PORTRAIT_BOX: Record<AvatarSize, { cls: string; px: number; scale: number }> = {
  sm: { cls: 'w-14 h-14', px: 56, scale: 1 },
  md: { cls: 'w-20 h-20', px: 80, scale: 4 / 3 },
  lg: { cls: 'w-28 h-28', px: 112, scale: 5 / 3 },
  stage: { cls: 'w-36 h-36', px: 144, scale: 2 },
  showcase: { cls: 'w-44 h-44', px: 176, scale: 7 / 3 },
};

/**
 * Monta as camadas oficiais 90x90 do personagem do Habitica em ordem Z exata:
 * back -> skin -> shirt -> armor -> hair_bangs -> hair_base -> hair_mustache ->
 * hair_beard -> body -> eyewear -> head -> headAccessory -> hair_flower -> shield -> weapon.
 *
 * Quando `flipX` está ativo (cônjuge), espelha horizontalmente ao redor do eixo
 * central do corpo (56.5px, 45px) para manter todos os itens 100% alinhados
 * e apontar armas para o lado externo.
 */
export const CharacterSpriteStack = React.memo(function CharacterSpriteStack({
  appearance,
  equipped,
  costume,
  useCostume = false,
  flipX = false,
  className = '',
  style,
}: CharacterSpriteStackProps) {
  const {
    skin,
    bodySize,
    shirt,
    hairStyle,
    hairBangs,
    hairColor,
    hairFlower,
    hairBeard,
    hairMustache,
  } = appearance;

  const visualGear = useMemo(
    () => (useCostume && costume ? costume : equipped) ?? {},
    [useCostume, costume, equipped]
  );

  const charLayers = useMemo(() => {
    const layers: {
      key: string;
      src: string;
      offset?: { marginLeft?: number; marginTop?: number };
    }[] = [];

    if (visualGear.back) {
      layers.push({
        key: 'back',
        src: getEquipmentSpritePath(visualGear.back, bodySize),
        offset: getEquipmentSpriteOffset(visualGear.back),
      });
    }

    layers.push(
      { key: 'skin', src: getAppearanceSpritePath(`skin_${skin}.png`) },
      { key: 'shirt', src: getAppearanceSpritePath(`${bodySize}_shirt_${shirt}.png`) }
    );

    if (visualGear.armor) {
      layers.push({
        key: 'armor',
        src: getEquipmentSpritePath(visualGear.armor, bodySize),
        offset: getEquipmentSpriteOffset(visualGear.armor),
      });
    }

    if (hairBangs > 0) {
      layers.push({
        key: 'hair_bangs',
        src: getAppearanceSpritePath(`hair_bangs_${hairBangs}_${hairColor}.png`),
      });
    }

    if (hairStyle > 0) {
      layers.push({
        key: 'hair_base',
        src: getAppearanceSpritePath(`hair_base_${hairStyle}_${hairColor}.png`),
      });
    }

    if (hairMustache && hairMustache > 0) {
      layers.push({
        key: 'hair_mustache',
        src: getAppearanceSpritePath(`hair_mustache_${hairMustache}_${hairColor}.png`),
      });
    }

    if (hairBeard && hairBeard > 0) {
      layers.push({
        key: 'hair_beard',
        src: getAppearanceSpritePath(`hair_beard_${hairBeard}_${hairColor}.png`),
      });
    }

    if (visualGear.body) {
      layers.push({
        key: 'body',
        src: getEquipmentSpritePath(visualGear.body, bodySize),
        offset: getEquipmentSpriteOffset(visualGear.body),
      });
    }

    if (visualGear.eyewear) {
      layers.push({
        key: 'eyewear',
        src: getEquipmentSpritePath(visualGear.eyewear, bodySize),
        offset: getEquipmentSpriteOffset(visualGear.eyewear),
      });
    }

    if (visualGear.head) {
      layers.push({
        key: 'head',
        src: getEquipmentSpritePath(visualGear.head, bodySize),
        offset: getEquipmentSpriteOffset(visualGear.head),
      });
    }

    if (visualGear.headAccessory) {
      layers.push({
        key: 'headAccessory',
        src: getEquipmentSpritePath(visualGear.headAccessory, bodySize),
        offset: getEquipmentSpriteOffset(visualGear.headAccessory),
      });
    }

    if (hairFlower && hairFlower > 0) {
      layers.push({
        key: 'hair_flower',
        src: getAppearanceSpritePath(`hair_flower_${hairFlower}.png`),
      });
    }

    const weaponIsTwoHanded = Boolean(
      visualGear.weapon && getEquipmentById(visualGear.weapon)?.twoHanded
    );

    if (visualGear.shield && !weaponIsTwoHanded) {
      layers.push({
        key: 'shield',
        src: getEquipmentSpritePath(visualGear.shield, bodySize),
        offset: getEquipmentSpriteOffset(visualGear.shield),
      });
    }

    if (visualGear.weapon) {
      layers.push({
        key: 'weapon',
        src: getEquipmentSpritePath(visualGear.weapon, bodySize),
        offset: getEquipmentSpriteOffset(visualGear.weapon),
      });
    }

    return layers;
  }, [
    visualGear,
    bodySize,
    skin,
    shirt,
    hairBangs,
    hairStyle,
    hairColor,
    hairMustache,
    hairBeard,
    hairFlower,
  ]);

  const combinedStyle: React.CSSProperties | undefined = flipX
    ? {
        ...style,
        transform: style?.transform ? `${style.transform} scaleX(-1)` : 'scaleX(-1)',
        transformOrigin: '56.5px 45px',
      }
    : style;

  return (
    <div
      className={`relative w-[90px] h-[90px] [image-rendering:pixelated] ${className}`}
      style={combinedStyle}
    >
      {charLayers.map((layer) => (
        <img
          key={layer.key}
          src={layer.src}
          alt=""
          draggable={false}
          className="absolute top-0 left-0 w-auto h-auto max-w-none max-h-none"
          style={
            layer.offset
              ? {
                  marginLeft: layer.offset.marginLeft,
                  marginTop: layer.offset.marginTop,
                }
              : undefined
          }
        />
      ))}
    </div>
  );
});

/**
 * Renderiza o Avatar do HabitQuest KTZ (v2.0):
 * - `variant="diorama"`: palco widescreen lógico 240x147px em escalas múltiplas de 1/3
 *   (4/3 = 320x196, 5/3 = 400x245) com ResizeObserver responsivo client-side seguro para SSR,
 *   separação física entre Mascote e Herói e suporte nativo a Cônjuge espelhado (`spouse`).
 * - `variant="portrait"`: recorte com zoom focado no torso/cabeça para mini-avatares (sm/md).
 */
export function CharacterAvatar({
  appearance,
  equipped,
  costume,
  useCostume = false,
  petId,
  size = 'md',
  variant,
  spouse = null,
  showPet,
  className = '',
}: CharacterAvatarProps) {
  const resolvedVariant: AvatarVariant =
    variant ?? (size === 'sm' || size === 'md' ? 'portrait' : 'diorama');
  const isDiorama = resolvedVariant === 'diorama';
  const effectiveShowPet = showPet ?? isDiorama;
  const background = appearance.background;
  const hasBg = Boolean(background && background !== 'none');
  const hasSpouse = Boolean(spouse);

  const containerRef = useRef<HTMLDivElement | null>(null);
  const [measuredWidth, setMeasuredWidth] = useState<number | null>(null);

  useEffect(() => {
    if (!isDiorama) return;
    const el = containerRef.current;
    if (!el || typeof ResizeObserver === 'undefined') return;

    const ro = new ResizeObserver((entries) => {
      for (const entry of entries) {
        const w = entry.contentRect.width;
        if (w > 0) {
          setMeasuredWidth((prev) => (prev === w ? prev : w));
        }
      }
    });
    ro.observe(el);
    return () => ro.disconnect();
  }, [isDiorama]);

  if (!isDiorama) {
    const portraitBox = PORTRAIT_BOX[size];
    return (
      <div
        className={`relative shrink-0 rounded-md bg-[#271b3d] border border-[#4f2a93] overflow-hidden select-none shadow-inner ${portraitBox.cls} ${className}`}
      >
        {hasBg ? (
          <img
            src={getAppearanceSpritePath(`background_${background}.png`)}
            alt=""
            draggable={false}
            className="absolute inset-0 w-full h-full object-cover object-bottom [image-rendering:pixelated]"
          />
        ) : (
          <div className="absolute inset-0 bg-gradient-to-b from-[#36205d] via-[#2a174a] to-[#1f1238]" />
        )}

        <div
          className="absolute w-[90px] h-[90px] [image-rendering:pixelated]"
          style={{
            left: 'calc(50% - 56.5px)',
            top: 'calc(50% - 38px)',
            transform: `scale(${portraitBox.scale})`,
            transformOrigin: '56.5px 38px',
          }}
        >
          <CharacterSpriteStack
            appearance={appearance}
            equipped={equipped}
            costume={costume}
            useCostume={useCostume}
          />
        </div>

        {useCostume && (
          <span
            className="absolute top-1 right-1 text-[9px] font-condensed font-bold uppercase px-1 py-0.2 rounded bg-black/65 text-[#24cc8f] border border-[#24cc8f]/40 z-10"
            title="Modo Fantasia Ativo"
          >
            Cos
          </span>
        )}
      </div>
    );
  }

  const targetWidth = DIORAMA_WIDTH[size];
  const effectiveWidth =
    measuredWidth !== null && measuredWidth < targetWidth - 1
      ? measuredWidth
      : targetWidth;
  const scale = effectiveWidth / STAGE_W;

  return (
    <div
      className={`relative shrink-0 rounded-md bg-[#271b3d] border border-[#4f2a93] overflow-hidden select-none shadow-inner max-w-full ${className}`}
    >
      <div
        ref={containerRef}
        className="relative aspect-[240/147] overflow-hidden"
        style={{ width: targetWidth, maxWidth: '100%' }}
      >
        {/* Palco Lógico Diorama 240x147px */}
        <div
          className="absolute top-0 left-0 w-[240px] h-[147px] [image-rendering:pixelated]"
          style={{
            transform: `scale(${scale})`,
            transformOrigin: 'top left',
          }}
        >
          {/* Camada de Fundo (Panorama Espelhado 1:1 dos 404 cenários Habitica 141x147) */}
          {hasBg ? (
            <>
              <img
                src={getAppearanceSpritePath(`background_${background}.png`)}
                alt=""
                draggable={false}
                className="absolute top-0 left-[-91px] w-[141px] h-[147px] max-w-none max-h-none [image-rendering:pixelated]"
                style={{ transform: 'scaleX(-1)' }}
              />
              <img
                src={getAppearanceSpritePath(`background_${background}.png`)}
                alt=""
                draggable={false}
                className="absolute top-0 left-[50px] w-[141px] h-[147px] max-w-none max-h-none [image-rendering:pixelated]"
              />
              <img
                src={getAppearanceSpritePath(`background_${background}.png`)}
                alt=""
                draggable={false}
                className="absolute top-0 left-[191px] w-[141px] h-[147px] max-w-none max-h-none [image-rendering:pixelated]"
                style={{ transform: 'scaleX(-1)' }}
              />
            </>
          ) : (
            <div className="absolute inset-0 bg-gradient-to-b from-[#36205d] via-[#2a174a] to-[#1f1238]" />
          )}

          {/* Herói Principal (centralizado quando solteiro, desliza à esquerda se casado) */}
          <div
            className="absolute top-[27px] w-[90px] h-[90px] transition-[left] duration-300"
            style={{ left: hasSpouse ? 54 : 69 }}
          >
            <CharacterSpriteStack
              appearance={appearance}
              equipped={equipped}
              costume={costume}
              useCostume={useCostume}
            />
          </div>

          {/* Cônjuge Espelhado (preparo arquitetural v2.0 para sistema de Casamento) */}
          {spouse && (
            <div
              className="absolute top-[27px] left-[114px] w-[90px] h-[90px]"
              title={spouse.name}
            >
              <CharacterSpriteStack
                appearance={spouse.appearance}
                equipped={spouse.equipped}
                costume={spouse.costume}
                useCostume={spouse.useCostume}
                flipX
              />
            </div>
          )}

          {/* Mascote separado fisicamente à esquerda do herói */}
          {effectiveShowPet && petId && (
            <img
              src={getPetSpritePath(petId)}
              alt="Mascote"
              draggable={false}
              className="absolute bottom-[3px] w-auto h-auto max-w-none max-h-none drop-shadow-[0_2px_2px_rgba(0,0,0,0.85)] transition-[left] duration-300"
              style={{ left: hasSpouse ? 3 : 6 }}
            />
          )}
        </div>
      </div>

      {/* Indicador discreto de Fantasia Ativa */}
      {useCostume && (
        <span
          className="absolute top-1 right-1 text-[9px] font-condensed font-bold uppercase px-1 py-0.2 rounded bg-black/65 text-[#24cc8f] border border-[#24cc8f]/40 z-10"
          title="Modo Fantasia Ativo"
        >
          Cos
        </span>
      )}
    </div>
  );
}
