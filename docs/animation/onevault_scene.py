"""OneVault, animated (Manim Community). Render:

    manim -r 1920,1080 --fps 30 onevault_scene.py OneVault

Example projects are fictional. Captions stay at least five seconds.
"""
from manim import *
import hashlib, os, subprocess

VOICE = os.environ.get("ONEVAULT_VOICE", "Ava (Premium)")
RATE = os.environ.get("ONEVAULT_RATE", "165")   # words per minute; the default is about 175
MIN_CAPTION = 6.5                               # seconds a caption stays, at least
SLOW_FACTOR = 1.5                               # the second half, from the refresh scene
SLOW_MIN_CAPTION = 8.5
SILENT = os.environ.get("ONEVAULT_SILENT") == "1"  # keep the voice timing, leave the audio out (to record over)
VOICE_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "voice")


def voice(text):
    """Narration for one line, made with macOS `say`; returns (wav path, seconds)."""
    os.makedirs(VOICE_DIR, exist_ok=True)
    key = hashlib.sha1(f"{VOICE}|{RATE}|{text}".encode()).hexdigest()[:12]
    wav = os.path.join(VOICE_DIR, key + ".wav")
    if not os.path.exists(wav):
        aiff = wav[:-4] + ".aiff"
        subprocess.run(["say", "-v", VOICE, "-r", RATE, "-o", aiff, text], check=True)
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", aiff, "-ar", "44100", wav], check=True)
        os.remove(aiff)
    out = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", wav],
                         capture_output=True, text=True, check=True)
    return wav, float(out.stdout.strip())

BG = "#0B0E14"
WHITE_ = "#ECEFF4"
GREY_ = "#8A93A3"
DIM = "#3A4250"
BLUE_ = "#58C4DD"
TEAL_ = "#5CD0B3"
GREEN_ = "#83C167"
GOLD_ = "#F0AC5F"
RED_ = "#FC6255"
PURPLE_ = "#A685E2"
PINK_ = "#E07A9A"
FONT = "Helvetica Neue"
MONO = "Menlo"

config.background_color = BG

PROJECTS = [  # name, description, colour, scene-1 position
    ("web-app", "a repo; work goes straight to main", BLUE_, [-4.7, 1.9, 0]),
    ("data-tool", "a repo; work goes through pull requests", PURPLE_, [4.7, 1.9, 0]),
    ("open-sim", "a public repo", GREEN_, [-5.2, -0.7, 0]),
    ("writing", "a claude.ai project, no repo", GOLD_, [5.2, -0.7, 0]),
    ("mobile-app", "", PINK_, [-2.7, -2.45, 0]),
    ("course", "", TEAL_, [2.7, -2.45, 0]),
]
COL_X = 4.85
COL_Y = [2.25, 1.1, -0.05, -1.2]


def T(s, size=28, color=WHITE_, bold=False, font=FONT, weight=None):
    return Text(s, font=font, font_size=size, color=color, weight=weight or (BOLD if bold else NORMAL))


def mark(colors):
    """The One-to-N mark: one vault, lines fanning out to N projects."""
    sq = RoundedRectangle(corner_radius=0.18, width=0.95, height=0.95, stroke_color=BLUE_, stroke_width=4,
                          fill_color=BLUE_, fill_opacity=0.18).move_to([-1.0, 0, 0])
    ys = [1.15, 0.69, 0.23, -0.23, -0.69, -1.15]
    dots = VGroup(*[Dot([1.9, y, 0], radius=0.14, color=c) for y, c in zip(ys, colors)])
    lines = VGroup(*[Line(sq.get_right(), d.get_center() + LEFT * 0.16, stroke_color=GREY_, stroke_width=2.5)
                     for d in dots])
    return VGroup(sq, lines, dots)


def edge_point(node, toward):
    """Where the line from a box's centre towards a point leaves the box."""
    b = node[0]
    c = b.get_center()
    v = toward - c
    sx = (b.width / 2) / abs(v[0]) if abs(v[0]) > 1e-6 else 1e9
    sy = (b.height / 2) / abs(v[1]) if abs(v[1]) > 1e-6 else 1e9
    return c + v * min(sx, sy)


def box(w, h, color, fill=0.10, sw=2.5, r=0.14):
    return RoundedRectangle(corner_radius=r, width=w, height=h, stroke_color=color, stroke_width=sw,
                            fill_color=color, fill_opacity=fill)


def glow(color, scale=1.0):
    return VGroup(*[Dot(radius=r * scale, color=color, fill_opacity=o)
                    for r, o in [(0.34, 0.07), (0.24, 0.14), (0.15, 0.32), (0.085, 1.0)]])


def doc_icon(color):
    page = box(0.34, 0.44, color, fill=0.25, sw=2, r=0.05)
    lines = VGroup(*[Line(LEFT * 0.1, RIGHT * 0.1, stroke_width=2, color=color).shift(UP * (0.1 - 0.09 * i))
                     for i in range(3)])
    return VGroup(page, lines.move_to(page))


def pill(text, color):
    t = T(text, 15, color, bold=True)
    b = RoundedRectangle(corner_radius=0.17, width=t.width + 0.36, height=0.36, stroke_color=color,
                         stroke_width=2, fill_color=color, fill_opacity=0.15)
    return VGroup(b, t.move_to(b))


class OneVault(Scene):
    slow = 1.0          # from the refresh scene on, everything runs SLOW_FACTOR times slower
    min_caption = MIN_CAPTION

    @property
    def clock(self):
        return self.renderer.time

    def play(self, *anims, **kw):
        # slow real animations only; Manim's own pauses (Wait) are timed by wait() below
        if self.slow != 1 and not any(isinstance(a, Wait) for a in anims):
            if "run_time" in kw:
                kw["run_time"] *= self.slow
            else:
                for a in anims:
                    if isinstance(a, Animation):
                        a.run_time *= self.slow
        super().play(*anims, **kw)

    def wait(self, duration=1.0, **kw):
        super().wait(duration * self.slow, **kw)

    def hold(self):
        """Wait until the current line has been heard, and the caption read."""
        left = getattr(self, "need", 0) - (self.clock - getattr(self, "since", 0))
        if left > 0:
            super().wait(left)

    def sound_at_clock(self, wav):
        self.add_sound(wav)

    def narrate(self, spoken, minimum=0.0):
        self.hold()
        wav, secs = voice(spoken)
        if not SILENT:
            self.sound_at_clock(wav)
        self.since, self.need = self.clock, max(minimum, secs + 0.9)

    def say(self, text, spoken=None, run_time=0.8):
        self.hold()
        if os.environ.get("ONEVAULT_DEBUG"):
            print(f"CAP {self.clock:6.1f} {text[:50]}", flush=True)
        new = T(text, 27, WHITE_)
        if new.width > 13.2:
            new.scale_to_fit_width(13.2)
        new.move_to(DOWN * 3.58).set_z_index(20)
        if getattr(self, "cap", None) is not None:
            self.play(FadeOut(self.cap, shift=UP * 0.12), run_time=0.25)
        self.cap = new
        wav, secs = voice(spoken or text)
        if not SILENT:
            self.sound_at_clock(wav)
        self.since, self.need = self.clock, max(self.min_caption, secs * self.slow + 1.2)
        self.play(FadeIn(new, shift=UP * 0.12), run_time=0.35)

    def construct(self):
        self.cap = None
        band = Rectangle(width=16, height=0.95, stroke_width=0, fill_color=BG, fill_opacity=0.92).move_to(DOWN * 3.58).set_z_index(19)
        self.add(band)

        colors = [p[2] for p in PROJECTS]

        # ================= 0. opening: the One-to-N mark =================
        m = mark(colors).move_to(UP * 1.75)
        name = T("OneVault", 80, WHITE_, weight=SEMIBOLD).move_to(DOWN * 0.45)
        tag = T("One-to-N Projects", 30, GREY_).next_to(name, DOWN, buff=0.3)
        self.narrate("One Vault. One to N projects.")
        self.play(GrowFromCenter(m[0]), run_time=0.6)
        self.play(LaggedStart(*[Create(l) for l in m[1]], lag_ratio=0.12),
                  LaggedStart(*[GrowFromCenter(d) for d in m[2]], lag_ratio=0.12), run_time=1.3)
        self.play(FadeIn(name, shift=UP * 0.15), run_time=0.8)
        self.play(FadeIn(tag, shift=UP * 0.1), run_time=0.6)
        self.wait(1.8)

        # ================= 1. you are the only link =================
        you = VGroup(Circle(radius=0.58, stroke_color=WHITE_, stroke_width=3, fill_color=BG, fill_opacity=1),
                     T("You", 30, WHITE_, bold=True)).move_to(UP * 0.1)
        nodes = []
        for pname, _, color, pos in PROJECTS:
            label = T(pname, 24, WHITE_, bold=True)
            b = box(label.width + 0.7, 0.8, color).move_to(pos)
            nodes.append(VGroup(b, label.move_to(b)))
        yc = you.get_center()
        links = [Line(yc + normalize(n.get_center() - yc) * 0.58, edge_point(n, yc), stroke_color=DIM, stroke_width=3)
                 for n in nodes]
        # the mark comes apart into the story: the One becomes you, the N become your projects
        self.hold()
        self.play(FadeOut(name), FadeOut(tag), FadeOut(m[1]), run_time=0.6)
        self.play(ReplacementTransform(m[0], you), *[ReplacementTransform(m[2][i], nodes[i]) for i in range(6)],
                  run_time=1.5)
        self.play(LaggedStart(*[Create(l) for l in links], lag_ratio=0.12), run_time=1.0)

        # each project: its own sessions and memory (little chat bubbles)
        chats = VGroup()
        for n, (_, _, color, _) in zip(nodes, PROJECTS):
            for k in range(3):
                c = box(0.2, 0.15, color, fill=0.6, sw=1, r=0.04)
                c.next_to(n, UP, buff=0.08).shift(RIGHT * (k - 1) * 0.28)
                chats.add(c)
        self.play(LaggedStart(*[FadeIn(c, shift=UP * 0.1) for c in chats], lag_ratio=0.04), run_time=1.2)
        self.say("Each project has its own Claude sessions and its own memory")
        self.wait(3.6)

        qs = [("is this current?", 0), ("what was decided?", 1), ("which one first?", 2), ("re-explain it, again", 3),
              ("is it blocked?", 4), ("what's next?", 5)]
        qmobs = VGroup()
        for text, i in qs:
            q = T(text, 22, RED_)
            q.move_to(nodes[i].get_center() * 0.55 + you.get_center() * 0.45 + UP * 0.28)
            q.add_background_rectangle(color=BG, opacity=0.9, buff=0.06)
            qmobs.add(q)
        self.say("Nothing looks across them, so you become the only link between them")
        self.play(LaggedStart(*[AnimationGroup(FadeIn(q, shift=(you.get_center() - q.get_center()) * 0.25),
                                               links[i].animate.set_stroke(RED_, opacity=0.8))
                                for i, q in enumerate(qmobs)], lag_ratio=0.35), run_time=3.0)
        self.play(you[0].animate.set_stroke(RED_, width=6), run_time=0.6)
        self.play(Wiggle(you, scale_value=1.12, rotation_angle=0.03 * TAU), run_time=1.0)
        self.wait(0.4)
        self.say("Statuses, priorities and decisions all live in your head")
        self.wait(3.6)

        # ================= 2. the vault =================
        self.play(FadeOut(qmobs), FadeOut(chats), *[Uncreate(l) for l in links], run_time=1.0)
        head = VGroup(T("OneVault", 40, BLUE_, bold=True), T("·  One-to-N", 34, WHITE_)).arrange(RIGHT, buff=0.25)
        head.to_edge(UP, buff=0.3)

        vault = box(5.6, 5.4, BLUE_, fill=0.06, sw=3, r=0.25).move_to([-4.0, 0.2, 0])
        vlabel = VGroup(T("THE VAULT", 20, BLUE_, bold=True), T("your notes, kept private", 18, GREY_)).arrange(RIGHT, buff=0.25)
        vlabel.move_to(vault.get_corner(UL) + RIGHT * (vlabel.width / 2 + 0.3) + DOWN * 0.32)

        def card(title_, sub, color, y, h=0.8):
            b = box(5.0, h, color, fill=0.08, sw=2).move_to([-4.0, y, 0])
            t1 = T(title_, 22, WHITE_, bold=True)
            t2 = T(sub, 17, GREY_)
            g = VGroup(t1, t2).arrange(DOWN, aligned_edge=LEFT, buff=0.08)
            g.move_to(b.get_center()).align_to(b, LEFT).shift(RIGHT * 0.25)
            return VGroup(b, t1, t2)

        you_card = card("You", "own the ranking and the decisions", WHITE_, 1.95)
        agent = card("Coordinating agent", "Claude in the vault: your partner", TEAL_, 0.95, 0.95)
        focus = card("Active Focus", "the ranking, top first", GREY_, -0.15)
        todo = card("TODO", "this week's plan and the time rules", GREY_, -1.05)
        decisions = card("Decisions", "one line each: what, why, where", GREY_, -1.95)

        # projects move into a column; the extra two become "+ N more"
        targets = []
        for i, (name, desc, color, _) in enumerate(PROJECTS[:4]):
            b = box(4.0, 1.0, color).move_to([COL_X, COL_Y[i], 0])
            n = T(name, 24, WHITE_, bold=True)
            d = T(desc, 15, GREY_)
            g = VGroup(n, d).arrange(DOWN, aligned_edge=LEFT, buff=0.1).move_to(b.get_center()).align_to(b, LEFT).shift(RIGHT * 0.22)
            targets.append(VGroup(b, n, d))
        more = T("… and N more", 20, GREY_).move_to([COL_X, -2.15, 0])

        self.play(Write(head), DrawBorderThenFill(vault), run_time=1.4)
        self.play(FadeIn(vlabel), ReplacementTransform(you, you_card),
                  *[ReplacementTransform(nodes[i], targets[i]) for i in range(4)],
                  *[nodes[i].animate.scale(0.3).move_to(more).set_opacity(0) for i in (4, 5)],
                  run_time=1.6)
        self.play(FadeIn(more), LaggedStart(*[FadeIn(c, shift=RIGHT * 0.2) for c in (agent, focus, todo, decisions)],
                                            lag_ratio=0.2), run_time=1.4)
        self.say("OneVault: one vault that coordinates all of them, and a partner to think with", "One Vault: one vault that coordinates all of them, and a partner to think with.")
        self.wait(4.0)

        # ================= 3. the read loop =================
        self.say("At every session start, each project's summary comes in, in one common format")
        port = agent[0].get_right() + LEFT * 0.05
        docs, flights = [], []
        for i, (_, _, color, _) in enumerate(PROJECTS[:4]):
            start = targets[i][0].get_left() + LEFT * 0.2
            d = doc_icon(color).move_to(start)
            path = ArcBetweenPoints(start, port + UP * (0.27 - 0.18 * i), angle=(0.5 if i < 2 else -0.5))
            docs.append(d)
            flights.append(Succession(FadeIn(d, scale=0.5, run_time=0.3),
                                      AnimationGroup(MoveAlongPath(d, path),
                                                     ShowPassingFlash(path.copy().set_stroke(color, width=5), time_width=0.5),
                                                     run_time=1.6),
                                      FadeOut(d, scale=0.2, run_time=0.3)))
        self.play(LaggedStart(*flights, lag_ratio=0.3), run_time=3.8)
        self.play(Indicate(agent[0], color=TEAL_, scale_factor=1.03), run_time=0.8)

        badges = []
        for i in range(4):
            p = pill("STALE: 2 changes", RED_) if i == 1 else pill("✓ current", GREEN_)
            p.move_to(targets[i][0].get_corner(UR) + LEFT * (p.width / 2 + 0.12) + DOWN * 0.24)
            badges.append(p)
        self.play(LaggedStart(*[GrowFromCenter(b) for b in badges], lag_ratio=0.25), run_time=1.4)
        self.play(Indicate(targets[1], color=RED_, scale_factor=1.04), run_time=0.9)
        self.wait(0.2)

        # the contract, up close
        dim = Rectangle(width=16, height=9, stroke_width=0, fill_color=BG, fill_opacity=0.82).set_z_index(5)
        sheet = box(7.4, 4.3, BLUE_, fill=0.0, sw=2.5, r=0.2).set_fill(BG, opacity=1).move_to([0.0, 0.1, 0]).set_z_index(6)
        lines = [("current: nothing landed on GitHub since", GREEN_), ("---", GREY_), ("status: active", WHITE_),
                 ("stage: v0.4 live on staging", WHITE_), ("next_action: build the onboarding flow", WHITE_),
                 ("blocked_on: nothing", WHITE_), ("---", GREY_), ("## What it is      ## Status", BLUE_),
                 ("## Features and scope", BLUE_), ("## Next big items", BLUE_)]
        body = VGroup(*[T(s, 17, c, font=MONO) for s, c in lines]).arrange(DOWN, aligned_edge=LEFT, buff=0.12)
        body.move_to(sheet).align_to(sheet, LEFT).shift(RIGHT * 0.35).set_z_index(7)
        sheet_title = T("web-app · docs/PROJECT-SUMMARY.md", 18, BLUE_, font=MONO).next_to(sheet, UP, buff=0.12).align_to(sheet, LEFT).set_z_index(7)
        self.play(FadeIn(dim), GrowFromPoint(sheet, targets[0][0].get_left()), FadeIn(sheet_title), run_time=1.0)
        self.play(LaggedStart(*[FadeIn(l, shift=RIGHT * 0.1) for l in body], lag_ratio=0.12), run_time=1.6)
        self.say("One summary: the same fields and four sections, checked against what landed on GitHub")
        self.wait(4.0)
        self.play(FadeOut(VGroup(sheet, body, sheet_title), scale=0.4), FadeOut(dim), run_time=0.8)

        # ================= 4. refresh (the second half runs slower, for narration) =================
        self.slow, self.min_caption = SLOW_FACTOR, SLOW_MIN_CAPTION
        self.say("A stale summary is rewritten in its own repo, when you ask")
        token = glow(GOLD_).move_to(port)
        tag = T("summary agent", 18, GOLD_, bold=True)
        tag.add_updater(lambda m: m.next_to(token, UP, buff=0.08))
        out_path = ArcBetweenPoints(port, targets[1][0].get_left(), angle=-0.4)
        back_path = ArcBetweenPoints(targets[1][0].get_left(), port + UP * 0.1, angle=-0.4)
        self.play(FadeIn(token, scale=0.3), FadeIn(tag), run_time=0.5)
        self.play(MoveAlongPath(token, out_path), run_time=1.3, rate_func=smooth)
        pen = VGroup(*[Line(LEFT * 0.9, RIGHT * 0.9, color=GOLD_, stroke_width=3).shift(DOWN * 0.13 * k) for k in range(3)])
        pen.move_to(targets[1][0].get_center() + DOWN * 0.05 + LEFT * 0.4)
        self.play(LaggedStart(*[Create(l) for l in pen], lag_ratio=0.3), Flash(targets[1][0].get_left(), color=GOLD_), run_time=1.2)
        new_badge = pill("✓ current", GREEN_).move_to(badges[1])
        self.play(FadeOut(pen), Transform(badges[1], new_badge), run_time=0.8)
        self.play(MoveAlongPath(token, back_path), run_time=1.2, rate_func=smooth)
        self.play(FadeOut(token), FadeOut(tag), Indicate(agent[0], color=TEAL_, scale_factor=1.03), run_time=0.7)
        tag.clear_updaters()
        self.wait(0.5)

        # ================= 5. planning with you =================
        bubble = VGroup(box(3.3, 0.62, WHITE_, fill=0.0, sw=2, r=0.3).set_fill(BG, opacity=1), T("This week's priorities", 22, WHITE_, bold=True))
        bubble[1].move_to(bubble[0])
        bubble.move_to([0.75, 2.6, 0])
        tail = Line(you_card[0].get_right(), bubble[0].get_left(), color=WHITE_, stroke_width=2)
        self.play(Indicate(you_card[0], color=WHITE_, scale_factor=1.03), Create(tail), FadeIn(bubble, shift=RIGHT * 0.2), run_time=1.0)
        self.say("Claude proposes a ranking from the facts; you decide", "Claude proposes a ranking from the facts. You decide.")

        order = [2, 0, 3, 1]          # as it comes in
        ranked = [0, 1, 3, 2]         # web-app, data-tool, writing, open-sim
        lengths = {0: 2.6, 1: 2.2, 3: 1.6, 2: 1.1}
        bars = {}
        for slot, i in enumerate(order):
            name, _, color, _ = PROJECTS[i]
            r = Rectangle(width=lengths[i], height=0.34, stroke_width=0, fill_color=color, fill_opacity=0.85)
            l = T(name, 16, WHITE_, bold=True)
            bars[i] = VGroup(r, l)
        y0, dy = 1.65, 0.6
        for slot, i in enumerate(order):
            r, l = bars[i]
            r.move_to([-0.45 + r.width / 2, y0 - dy * slot, 0])
            l.next_to(r, UP, buff=0.04).align_to(r, LEFT)
        self.play(LaggedStart(*[GrowFromEdge(bars[i][0], LEFT) for i in order], lag_ratio=0.15),
                  LaggedStart(*[FadeIn(bars[i][1]) for i in order], lag_ratio=0.15), run_time=1.4)
        self.wait(0.5)
        nums = VGroup()
        moves = []
        for slot, i in enumerate(ranked):
            moves.append(bars[i].animate.shift(UP * ((y0 - dy * slot) - bars[i][0].get_y())))
            nums.add(T(str(slot + 1), 22, GOLD_, bold=True).move_to([-0.75, y0 - dy * slot, 0]))
        self.play(*moves, run_time=1.4, rate_func=smooth)
        self.play(LaggedStart(*[Write(n) for n in nums], lag_ratio=0.15), Circumscribe(focus[0], color=GOLD_), run_time=1.2)
        new_focus = T("1 web-app · 2 data-tool · 3 writing · 4 open-sim", 15, WHITE_).move_to(focus[2]).align_to(focus[2], LEFT)
        self.play(Transform(focus[2], new_focus), run_time=0.7)
        self.wait(1.0)

        self.say("The ranking becomes the week, within your own time rules")
        days = VGroup()
        for k, dname in enumerate(["Mon", "Tue", "Wed", "Thu", "Fri"]):
            c = box(0.56, 0.56, DIM, fill=0.25, sw=1.5, r=0.08).move_to([-0.45 + 0.64 * k + 0.28, -0.95, 0])
            days.add(VGroup(c, T(dname, 15, GREY_).next_to(c, DOWN, buff=0.06)))
        self.play(LaggedStart(*[FadeIn(d, shift=UP * 0.1) for d in days], lag_ratio=0.1), run_time=0.9)
        plan = [(0, 0), (0, 1), (1, 2), (3, 3)]  # (project, day)
        blocks = []
        for i, k in plan:
            color = PROJECTS[i][2]
            blk = box(0.44, 0.44, color, fill=0.85, sw=0, r=0.06).move_to(days[k][0])
            blocks.append(blk)
        self.play(LaggedStart(*[TransformFromCopy(bars[i][0], blocks[j]) for j, (i, _) in enumerate(plan)], lag_ratio=0.3), run_time=2.0)
        waits = T("open-sim waits", 17, GREEN_).next_to(days, DOWN, buff=0.35).align_to(days, LEFT)
        self.play(FadeIn(waits), Circumscribe(todo[0], color=GOLD_), run_time=1.0)
        new_todo = T("This week: web-app onboarding; open-sim waits", 15, WHITE_).move_to(todo[2]).align_to(todo[2], LEFT)
        self.play(Transform(todo[2], new_todo), run_time=0.7)
        self.wait(1.0)

        self.say("Every call goes into the decision log, so nothing settled gets reopened")
        new_dec = T("+ open-sim paused until the pilot starts", 15, GOLD_).move_to(decisions[2]).align_to(decisions[2], LEFT)
        self.play(Circumscribe(decisions[0], color=GOLD_), run_time=0.9)
        old_dec = decisions[2]
        self.play(FadeOut(old_dec), run_time=0.3)
        decisions.remove(old_dec)
        self.play(Write(new_dec), run_time=1.4)
        self.wait(1.6)
        panel = VGroup(bubble, tail, nums, *bars.values(), days, *blocks, waits)
        self.play(FadeOut(panel), run_time=0.8)

        # ================= 6. one way =================
        self.say("One way only: projects never read the vault, so your notes stay private", "One way only. Projects never read the vault, so your notes stay private.")
        start = targets[2][0].get_left()
        hit = [vault.get_right()[0] + 0.05, start[1], 0]
        probe = DashedLine(start, hit, color=GREY_, stroke_width=4, dash_length=0.12)
        self.play(Create(probe), run_time=1.0)
        shield = vault.copy().set_fill(opacity=0).set_stroke(BLUE_, width=9, opacity=0.9)
        cross = VGroup(Line(UL * 0.25, DR * 0.25, color=RED_, stroke_width=8),
                       Line(UR * 0.25, DL * 0.25, color=RED_, stroke_width=8)).move_to(hit)
        self.play(ShowPassingFlash(shield, time_width=0.6), probe.animate.set_color(RED_), GrowFromCenter(cross), run_time=1.0)
        self.play(Flash(hit, color=RED_, flash_radius=0.5), run_time=0.6)
        self.wait(1.8)
        self.play(FadeOut(probe), FadeOut(cross), run_time=0.6)

        # ================= 7. end card =================
        self.hold()
        everything = VGroup(head, vault, vlabel, you_card, agent, focus, todo, decisions, new_dec, *targets, *badges, more)
        self.play(FadeOut(self.cap), everything.animate.scale(0.2).move_to(ORIGIN).set_opacity(0), run_time=1.2)
        self.cap = None
        m2 = mark(colors).scale(0.8).move_to(UP * 1.55)
        name2 = T("OneVault", 72, WHITE_, weight=SEMIBOLD).move_to(DOWN * 0.15)
        tag2 = T("One-to-N Projects: a second brain for everything you build with Claude", 26, GREY_).next_to(name2, DOWN, buff=0.3)
        url = T("github.com/spz0git/onevault", 24, GREY_).next_to(tag2, DOWN, buff=0.55)
        self.narrate("One Vault. A second brain, for everything you build with Claude.")
        self.play(GrowFromCenter(m2[0]), run_time=0.5)
        self.play(LaggedStart(*[Create(l) for l in m2[1]], lag_ratio=0.1),
                  LaggedStart(*[GrowFromCenter(d) for d in m2[2]], lag_ratio=0.1), run_time=1.1)
        self.play(FadeIn(name2, shift=UP * 0.15), run_time=0.8)
        self.play(FadeIn(tag2, shift=UP * 0.1), run_time=0.6)
        self.play(FadeIn(url), run_time=0.5)
        self.hold()
        self.wait(2.0)
