"""Single installer contains item definitions, never writes Inventory tables."""
import re
import unittest
from test_feather_boundary import ROOT

class ItemSeedTest(unittest.TestCase):
    def test_seed_covers_established_items_through_inventory_provider(self):
        source=(ROOT/'server/database.lua').read_text()
        names=set(re.findall(r'\{name="([a-z_]+)",displayName=',source))
        self.assertEqual(len(names),20)
        self.assertIn('horsebrush',names)
        self.assertIn('horse_saddlebag',names)
        self.assertIn('consumable_horse_reviver',names)
        self.assertIn("'EnsureItemDefinitions'",source)
        self.assertNotIn('INSERT INTO items',source)
        self.assertNotIn('UPDATE items',source)
        self.assertFalse(list((ROOT/'database').glob('*.sql')))
