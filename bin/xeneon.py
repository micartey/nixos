#!/usr/bin/env nix-shell
#! nix-shell -i python3 -p "python3.withPackages (p: [ p.tkinter ])" ddcutil

import json
import re
import subprocess
import tkinter as tk
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from tkinter import ttk


CONTROLS = {"10": "Brightness", "12": "Contrast", "16": "Red", "18": "Green", "1A": "Blue"}
PROFILE = Path(__file__).resolve().parents[1] / "dots/xeneon/settings.json"


def ddc(*args):
    result = subprocess.run(["ddcutil", *args], capture_output=True, text=True, timeout=25)
    if result.returncode:
        raise RuntimeError(result.stderr.strip() or result.stdout.strip() or "DDC failed")
    return result.stdout


def connect():
    displays = re.split(r"(?m)^\S", ddc("detect", "--terse"))
    buses = [bus for display in displays if "CRX:XENEON EDGE:" in display
             for bus in re.findall(r"/dev/i2c-(\d+)", display)]
    if len(buses) != 1:
        raise RuntimeError(f"Expected one XENEON EDGE, found {len(buses)}.")
    return buses[0], read_settings(buses[0])


def read_settings(bus):
    output = ddc("--bus", bus, "getvcp", *CONTROLS, "14", "--terse")
    if not re.search(r"(?im)^VCP 14 CNC .*x0b\s*$", output):
        raise RuntimeError("Select the User 1 color preset to adjust RGB gains.")
    values = {code: round(100 * int(value) / int(limit))
              for code, value, limit in re.findall(r"VCP (\w+) C (\d+) (\d+)", output)}
    if values.keys() != CONTROLS.keys():
        raise RuntimeError("Could not read all five sliders.")
    return values


def load_profile():
    settings = json.loads(PROFILE.read_text())
    if not isinstance(settings, dict) or any(
        type(settings.get(name)) is not int or not 0 <= settings[name] <= 100
        for name in CONTROLS.values()
    ):
        raise ValueError(f"Expected integer percentages in {PROFILE.name}")
    return {code: settings[name] for code, name in CONTROLS.items()}


def apply(bus, changes, save):
    if changes:
        args = [part for code, value in changes.items() for part in (code, str(value))]
        ddc("--bus", bus, "--noverify", "setvcp", *args)
    actual = read_settings(bus)
    if save:
        ddc("--bus", bus, "scs")
        settings = {name: actual[code] for code, name in CONTROLS.items()}
        PROFILE.parent.mkdir(parents=True, exist_ok=True)
        PROFILE.write_text(json.dumps(settings, indent=2) + "\n")
    return actual


class Panel:
    def __init__(self, root, worker):
        self.root, self.worker = root, worker
        self.timer = None
        self.busy = False
        root.title("XENEON EDGE · Display controls")
        frame = ttk.Frame(root, padding=18)
        frame.pack(fill="both", expand=True)
        frame.columnconfigure(1, weight=1)
        self.status = tk.StringVar(value="Connecting to XENEON EDGE…")
        ttk.Label(frame, textvariable=self.status, wraplength=430).grid(
            row=0, columnspan=3, sticky="w", pady=(0, 10))
        self.values = {}
        self.widgets = []
        for row, (code, label) in enumerate(CONTROLS.items(), 1):
            ttk.Label(frame, text=label).grid(row=row, column=0, sticky="w")
            value = self.values[code] = tk.IntVar()
            scale = ttk.Scale(frame, from_=0, to=100, length=270)
            scale.grid(row=row, column=1, sticky="ew", padx=12, pady=7)
            scale.configure(variable=value, command=lambda x, v=value: self.change(v, x))
            number = ttk.Spinbox(frame, from_=0, to=100, width=4, textvariable=value,
                                 state="readonly", command=self.schedule)
            number.grid(row=row, column=2)
            self.widgets.extend([scale, number])

        sample = tk.Frame(frame, bg="white", padx=14, pady=12)
        sample.grid(row=6, columnspan=3, sticky="ew", pady=14)
        for text, color in [("How does this page look?", "#191919"),
                            ("Can you read light gray text on white?", "#777777")]:
            tk.Label(sample, text=text, fg=color, bg="white").pack(anchor="w")
        strip = tk.Frame(sample)
        strip.pack(fill="x", pady=(10, 0))
        for shade in ("cccccc", "dddddd", "e8e8e8", "f0f0f0", "f8f8f8", "ffffff"):
            tk.Frame(strip, bg="#" + shade, height=26).pack(side="left", expand=True, fill="x")

        buttons = ttk.Frame(frame)
        buttons.grid(row=7, columnspan=3, sticky="ew")
        for label, action in [("Reset to opening values", self.reset),
                              ("Load saved", self.load),
                              ("Save to monitor + file", lambda: self.flush(save=True))]:
            button = ttk.Button(buttons, text=label, command=action)
            button.pack(side="left", expand=True, fill="x", padx=2)
            self.widgets.append(button)
        self.enable(False)
        self.run(connect, self.ready)

    def enable(self, enabled):
        for widget in self.widgets:
            widget.state(["!disabled" if enabled else "disabled"])

    def run(self, task, done):
        self.busy = True
        future = self.worker.submit(task)

        def finish():
            if not future.done():
                self.root.after(50, finish)
                return
            self.busy = False
            try:
                result = future.result()
            except Exception as error:
                self.status.set(str(error))
                if hasattr(self, "bus"):
                    self.current = {}
                    self.enable(True)
                return
            done(result)

        finish()

    def ready(self, result):
        self.bus, self.initial = result
        self.current = self.initial
        self.show(self.initial)
        self.enable(True)
        self.status.set(f"XENEON EDGE · Bus {self.bus} · Live adjustments (%)")

    def show(self, settings):
        for code, value in settings.items():
            self.values[code].set(value)

    def change(self, variable, value):
        variable.set(round(float(value)))
        self.schedule()

    def schedule(self):
        if self.timer:
            self.root.after_cancel(self.timer)
        self.timer = self.root.after(200, self.flush)

    def reset(self):
        self.show(self.initial)
        self.schedule()

    def load(self):
        try:
            self.show(load_profile())
        except (OSError, ValueError) as error:
            self.status.set(str(error))
            return
        self.schedule()

    def flush(self, save=False):
        if self.timer:
            self.root.after_cancel(self.timer)
            self.timer = None
        if self.busy:
            self.timer = self.root.after(100, lambda: self.flush(save))
            if save:
                self.enable(False)
            return
        target = {code: value.get() for code, value in self.values.items()}
        changes = {k: v for k, v in target.items() if self.current.get(k) != v}
        if save:
            self.enable(False)
        self.status.set("Saving…" if save else "Applying…")

        def updated(actual):
            self.current = actual
            if not self.timer:
                self.show(actual)
                self.enable(True)
            self.status.set("Saved to monitor + dots/xeneon/settings.json" if save else "Live · Applied")

        self.run(lambda: apply(self.bus, changes, save), updated)


if __name__ == "__main__":
    root = tk.Tk()
    with ThreadPoolExecutor(max_workers=1) as worker:
        Panel(root, worker)
        root.mainloop()
