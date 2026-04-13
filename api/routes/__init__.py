"""API Routes package"""
import sys
from pathlib import Path

# Add parent directory to path for imports
api_dir = Path(__file__).parent.parent
if str(api_dir) not in sys.path:
    sys.path.insert(0, str(api_dir))
