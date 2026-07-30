#!/usr/bin/env python3
"""Generate CurseForge store screenshots (720x600, default theme). Not in-game pixels."""

from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

W, H = 720, 600
OUT = Path(__file__).resolve().parent.parent / "docs" / "assets" / "screenshots"

C = {
    "bg": (8, 8, 14),
    "bg2": (14, 12, 20),
    "elev": (20, 16, 24),
    "surf": (26, 21, 34),
    "gold": (212, 175, 55),
    "wine": (107, 29, 58),
    "bordeaux": (140, 42, 58),
    "txt": (242, 240, 245),
    "txt2": (168, 156, 184),
    "muted": (122, 112, 136),
    "border": (58, 50, 72),
    "success": (69, 196, 176),
    "info": (107, 140, 206),
    "trial": (183, 148, 246),
    "warn": (212, 168, 75),
    "err": (196, 92, 92),
}


def font(size, bold=False):
    names = ["segoeuib.ttf", "segoeui.ttf", "arialbd.ttf", "arial.ttf", "DejaVuSans-Bold.ttf", "DejaVuSans.ttf"]
    if not bold:
        names = names[1::2] + names[::2]
    for n in names:
        try:
            return ImageFont.truetype(n, size)
        except OSError:
            continue
    return ImageFont.load_default()


def rect(d, xy, fill, outline=None, width=1):
    d.rectangle(xy, fill=fill, outline=outline, width=width)


def text(d, xy, s, col, fnt, anchor=None):
    d.text(xy, s, fill=col, font=fnt, anchor=anchor)


def chrome(draw, active_tab):
    rect(draw, (0, 0, W, H), C["bg"])
    rect(draw, (0, 0, W, 36), C["bg2"], C["border"])
    text(draw, (14, 18), "Guild", C["gold"], font(15, True), "lm")
    text(draw, (58, 18), "Beacon", C["bordeaux"], font(15, True), "lm")
    text(draw, (W - 14, 18), "v1.1.0", C["muted"], font(11), "rm")
    tabs = ["Vue", "Messages", "Campagnes", "Effectif", "Réglages"]
    x = 12
    for t in tabs:
        w = draw.textlength(t, font=font(11)) + 20
        col = C["gold"] if t == active_tab else C["txt2"]
        bg = C["surf"] if t == active_tab else C["bg2"]
        rect(draw, (x, 44, x + w, 68), bg, C["border"] if t == active_tab else None)
        if t == active_tab:
            rect(draw, (x, 66, x + w, 68), C["wine"])
        text(draw, (x + w // 2, 56), t, col, font(11), "mm")
        x += w + 4
    rect(draw, (0, 70, W, 71), C["border"])


def sidebar(draw, items, sel=0):
    sw = 220
    rect(draw, (0, 71, sw, H), C["bg2"], C["border"])
    y = 84
    for i, (name, sub, badge) in enumerate(items):
        h = 52
        bg = C["surf"] if i == sel else C["bg2"]
        rect(draw, (8, y, sw - 8, y + h - 4), bg, C["gold"] if i == sel else C["border"])
        text(draw, (18, y + 14), name, C["txt"] if i == sel else C["txt2"], font(12, True), "lm")
        text(draw, (18, y + 32), sub, C["muted"], font(10), "lm")
        if badge:
            bw = draw.textlength(badge, font=font(9)) + 10
            rect(draw, (sw - 18 - bw, y + 10, sw - 18, y + 26), C["wine"])
            text(draw, (sw - 18 - bw // 2, y + 18), badge, C["txt"], font(9), "mm")
        y += h
    return sw


def shot_messages():
    im = Image.new("RGB", (W, H), C["bg"])
    d = ImageDraw.Draw(im)
    chrome(d, "Messages")
    sw = sidebar(
        d,
        [
            ("Khalandras", "Démoniste · 720 ilvl", "Nouveau"),
            ("Noxira", "Mage · 715 ilvl", "Contacté"),
            ("TrialBob", "Guerrier · 698 ilvl", "Essai"),
            ("OldContact", "Chasseur · 705 ilvl", ""),
        ],
        0,
    )
    px = sw + 16
    rect(d, (px, 84, W - 12, 130), C["elev"], C["border"])
    text(d, (px + 12, 98), "Khalandras — Démoniste", C["gold"], font(13, True), "lm")
    text(d, (px + 12, 118), "MP reçu il y a 2 h · RIO 2840", C["muted"], font(10), "lm")
    # toolbar pills
    for i, (lbl, on) in enumerate([("Tous", True), ("Nouveaux", False), ("Essai", False)]):
        tw = d.textlength(lbl, font=font(10)) + 16
        bx = px + 12 + i * (tw + 6)
        rect(d, (bx, 140, bx + tw, 158), C["wine"] if on else C["surf"], C["border"])
        text(d, (bx + tw // 2, 149), lbl, C["txt"] if on else C["txt2"], font(10), "mm")
    rect(d, (W - 120, 138, W - 14, 160), C["wine"])
    text(d, (W - 67, 149), "Répondre", C["txt"], font(10, True), "mm")
    # thread
    y = 172
    for who, msg, mine in [
        ("Khalandras", "Bonjour, je cherche une guilde HC progress.", False),
        ("Vous", "Salut ! On recrute démo pour le roster.", True),
        ("Khalandras", "Parfait, dispo pour un essai jeudi ?", False),
    ]:
        bubble_w = 380
        bx = W - 28 - bubble_w if mine else px + 8
        rect(d, (bx, y, bx + bubble_w, y + 44), C["surf"] if mine else C["elev"], C["border"])
        text(d, (bx + 10, y + 10), who, C["gold"] if not mine else C["bordeaux"], font(10, True), "lm")
        text(d, (bx + 10, y + 26), msg, C["txt2"], font(10), "lm")
        y += 52
    rect(d, (px, H - 52, W - 12, H - 14), C["elev"], C["border"])
    text(d, (px + 12, H - 33), "Statut pipeline", C["muted"], font(10), "lm")
    for i, (st, col) in enumerate([("Nouveau", C["gold"]), ("Contacté", C["info"]), ("Essai", C["trial"])]):
        sx = px + 100 + i * 90
        rect(d, (sx, H - 40, sx + 72, H - 22), col)
        text(d, (sx + 36, H - 31), st, C["bg"], font(9, True), "mm")
    return im


def shot_campaigns():
    im = Image.new("RGB", (W, H), C["bg"])
    d = ImageDraw.Draw(im)
    chrome(d, "Campagnes")
    # simulation banner
    rect(d, (0, 71, W, 99), (40, 28, 18))
    rect(d, (0, 71, 4, 99), C["warn"])
    text(d, (16, 85), "MODE SIMULATION — aucun message ne sera envoyé", C["warn"], font(11, True), "lm")
    px = 16
    rect(d, (px, 110, W - 16, 200), C["elev"], C["border"])
    text(d, (px + 12, 124), "Campagne recrutement M+", C["gold"], font(13, True), "lm")
    text(d, (px + 12, 144), "Prochain envoi : demain 20:00 · Canaux : /g, /2", C["txt2"], font(10), "lm")
    text(d, (px + 12, 162), "[GB] Recrute démo / chasseur 720+ — MP pour infos", C["muted"], font(10), "lm")
    rect(d, (px + 12, 172, px + 100, 192), C["surf"], C["border"])
    text(d, (px + 56, 182), "Modifier", C["txt2"], font(10), "mm")
    rect(d, (W - 130, 172, W - 28, 192), C["wine"])
    text(d, (W - 79, 182), "Tester (sim)", C["txt"], font(10, True), "mm")
    # list
    y = 214
    text(d, (px, y), "Historique récent", C["gold"], font(11, True), "lm")
    y += 22
    for status, ch, when in [
        ("Simulé", "/g", "Aujourd'hui 14:02"),
        ("Simulé", "/2", "Hier 20:00"),
        ("LIVE", "/g", "Lun 20:00"),
    ]:
        rect(d, (px, y, W - 16, y + 36), C["surf"], C["border"])
        sc = C["warn"] if status == "Simulé" else C["success"]
        rect(d, (px + 8, y + 10, px + 68, y + 26), sc)
        text(d, (px + 38, y + 18), status, C["bg"], font(9, True), "mm")
        text(d, (px + 80, y + 18), ch + " · " + when, C["txt2"], font(10), "lm")
        y += 42
    rect(d, (px, H - 70, W - 16, H - 20), C["bg2"], C["border"])
    text(d, (px + 12, H - 52), "Responsable posts auto : OfficierPrincipal", C["muted"], font(10), "lm")
    text(d, (px + 12, H - 32), "Leader balise actif sur ce client", C["success"], font(10), "lm")
    return im


def shot_contact():
    im = Image.new("RGB", (W, H), C["bg"])
    d = ImageDraw.Draw(im)
    chrome(d, "Messages")
    sw = sidebar(d, [("Khalandras", "Démoniste", "Nouveau")], 0)
    px = sw + 16
    rect(d, (px, 84, W - 12, H - 14), C["elev"], C["border"])
    text(d, (px + 16, 100), "Profil joueur", C["gold"], font(12, True), "lm")
    rect(d, (px + 16, 118, px + 76, 182), C["surf"], C["border"])
    text(d, (px + 46, 150), "DH", C["bordeaux"], font(14, True), "mm")
    text(d, (px + 90, 124), "Khalandras", C["txt"], font(14, True), "lm")
    text(d, (px + 90, 146), "Démoniste Affliction · Khaz Modan", C["txt2"], font(10), "lm")
    text(d, (px + 90, 164), "RIO 2840 · ilvl 720 · Hors ligne", C["muted"], font(10), "lm")
    y = 200
    for label, val in [
        ("Statut", "Nouveau"),
        ("Dernière activité", "MP il y a 2 h"),
        ("Tags", "M+, HC"),
        ("Notes", "Bon historique M+ — à contacter pour essai"),
    ]:
        text(d, (px + 16, y), label, C["muted"], font(10), "lm")
        text(d, (px + 140, y), val, C["txt2"], font(10), "lm")
        y += 24
    rect(d, (px + 16, y + 8, px + 200, y + 36), C["wine"])
    text(d, (px + 108, y + 22), "Passer en contacté", C["txt"], font(10, True), "mm")
    y += 56
    text(d, (px + 16, y), "Historique MP", C["gold"], font(11, True), "lm")
    y += 20
    for line in ["[14:02] Khalandras : Bonjour, guilde HC ?", "[14:15] Vous : Salut, on recrute !"]:
        text(d, (px + 16, y), line, C["txt2"], font(10), "lm")
        y += 18
    return im


def shot_roster():
    im = Image.new("RGB", (W, H), C["bg"])
    d = ImageDraw.Draw(im)
    chrome(d, "Effectif")
    px = 16
    rect(d, (px, 84, 280, H - 14), C["bg2"], C["border"])
    text(d, (px + 12, 98), "Roster raid", C["gold"], font(11, True), "lm")
    y = 118
    for name, role, tier in [
        ("OfficierPrincipal", "Tank", "S"),
        ("Khalandras", "DPS", "A"),
        ("HealMain", "Heal", "S"),
        ("TrialBob", "DPS", "B"),
    ]:
        rect(d, (px + 8, y, 272, y + 40), C["surf"] if name == "TrialBob" else C["elev"], C["border"])
        text(d, (px + 16, y + 12), name, C["txt"], font(10, True), "lm")
        text(d, (px + 16, y + 26), role, C["muted"], font(9), "lm")
        tc = C["gold"] if tier == "S" else C["warn"] if tier == "A" else C["txt2"]
        text(d, (252, y + 20), "BiS " + tier, tc, font(9, True), "rm")
        y += 46
    rx = 296
    rect(d, (rx, 84, W - 16, 220), C["elev"], C["border"])
    text(d, (rx + 12, 98), "TrialBob — fiche essai", C["gold"], font(12, True), "lm")
    text(d, (rx + 12, 120), "Guerrier Fury · 3 raids assistés", C["txt2"], font(10), "lm")
    text(d, (rx + 12, 140), "Présence : 92 % · DPS correct", C["muted"], font(10), "lm")
    rect(d, (rx + 12, 158, rx + 120, 180), C["success"])
    text(d, (rx + 66, 169), "Valider", C["bg"], font(10, True), "mm")
    rect(d, (rx + 130, 158, rx + 230, 180), C["surf"], C["border"])
    text(d, (rx + 180, 169), "Bench", C["txt2"], font(10), "mm")
    rect(d, (rx, 232, W - 16, H - 14), C["bg2"], C["border"])
    text(d, (rx + 12, 248), "Bench roulette (anonyme)", C["gold"], font(11, True), "lm")
    text(d, (rx + 12, 270), "Prochain tirage : vendredi — noms masqués", C["muted"], font(10), "lm")
    for i, lbl in enumerate(["Joueur A", "Joueur B", "Joueur C"]):
        bx = rx + 12 + i * 130
        rect(d, (bx, 290, bx + 118, 330), C["surf"], C["border"])
        text(d, (bx + 59, 310), lbl, C["txt2"], font(10), "mm")
    return im


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    shots = [
        ("01-messages.png", shot_messages),
        ("02-campaigns-simulation.png", shot_campaigns),
        ("03-contact-profile.png", shot_contact),
        ("04-roster.png", shot_roster),
    ]
    for name, fn in shots:
        fn().save(OUT / name, "PNG")
        print("wrote", OUT / name)


if __name__ == "__main__":
    main()
