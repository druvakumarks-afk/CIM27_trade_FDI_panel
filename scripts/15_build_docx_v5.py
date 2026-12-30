import random
from pathlib import Path
import importlib.util

import numpy as np

# Rule 3: Seed set at the top of every script
random.seed(2026)
np.random.seed(2026)

# Reuse docx builder logic from 09_build_docx.py for v5 paths without modifying prior drafts
spec = importlib.util.spec_from_file_location("build_docx", Path("scripts/09_build_docx.py"))
mod = importlib.util.module_from_spec(spec)
spec.loader.exec_module(mod)

mod.MD_PATH = Path("docs/paper_draft_v5.md")
mod.DOCX_PATH = Path("docs/paper_draft_v5.docx")

if __name__ == "__main__":
    mod.main()
