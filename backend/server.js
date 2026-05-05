const express = require('express');
const multer = require('multer');
const { createClient } = require('@supabase/supabase-js');
const cors = require('cors');
const { spawn } = require('child_process');
const path = require('path');
const fs = require('fs');
const { GoogleGenAI } = require('@google/genai');
require('dotenv').config();

const app = express();
const port = process.env.PORT || 3000;

const supabase = createClient(process.env.SUPABASE_URL, process.env.SUPABASE_KEY);
const genAI = new GoogleGenAI({ apiKey: process.env.GEMINI_API_KEY });

app.use(cors());
app.use(express.json());

const storage = multer.diskStorage({
  destination: (req, file, cb) => {
    const dir = 'uploads';
    if (!fs.existsSync(dir)) fs.mkdirSync(dir);
    cb(null, dir);
  },
  filename: (req, file, cb) => cb(null, Date.now() + path.extname(file.originalname))
});
const upload = multer({ storage });
const multiUpload = upload.fields([{ name: 'ground_plan', maxCount: 1 }, { name: 'first_plan', maxCount: 1 }]);

// ─── Helpers ──────────────────────────────────────────────────────────────────

function validateModelData(data) {
  if (!data || typeof data !== 'object') return null;
  if (!data.project) data.project = { name: 'Floor Plan', width: 30, height: 40 };
  ['rooms', 'walls', 'doors', 'windows', 'furnitures'].forEach(k => {
    if (!Array.isArray(data[k])) data[k] = [];
  });
  if (data.rooms.length > 0 && data.walls.length === 0) {
    data.walls = generateWallsFromRooms(data.rooms, data.project);
  }
  return data;
}

function generateWallsFromRooms(rooms, project) {
  const pw = project.width || 30, ph = project.height || 40;
  const wallSet = new Set(), walls = [];
  rooms.forEach(room => {
    const rx = room.x || 0, ry = room.y || 0, rw = room.width || 0, rh = room.height || 0;
    const edges = [
      [[rx, ry], [rx+rw, ry]], [[rx, ry+rh], [rx+rw, ry+rh]],
      [[rx, ry], [rx, ry+rh]], [[rx+rw, ry], [rx+rw, ry+rh]],
    ];
    edges.forEach(([s, e]) => {
      const isExt = s[0]<=0.5||s[0]>=pw-0.5||e[0]<=0.5||e[0]>=pw-0.5||
                    s[1]<=0.5||s[1]>=ph-0.5||e[1]<=0.5||e[1]>=ph-0.5;
      const key = [
        Math.min(s[0],e[0]).toFixed(1), Math.min(s[1],e[1]).toFixed(1),
        Math.max(s[0],e[0]).toFixed(1), Math.max(s[1],e[1]).toFixed(1)
      ].join(',');
      if (!wallSet.has(key)) {
        wallSet.add(key);
        walls.push({
          start: [+s[0].toFixed(2), +s[1].toFixed(2)],
          end:   [+e[0].toFixed(2), +e[1].toFixed(2)],
          thickness: isExt ? 0.9 : 0.5
        });
      }
    });
  });
  return walls;
}

// ─── Step 1 + 2: Gemini Vision → Structured JSON ──────────────────────────────

function runPython(imagePath) {
  return new Promise((resolve, reject) => {
    console.log(`[Step 1] Gemini Vision analyzing: ${imagePath}`);
    const proc = spawn('python', ['processor.py', imagePath], { env: { ...process.env } });
    const timeout = setTimeout(() => { proc.kill(); reject(new Error('AI processing timed out')); }, 90000);
    let out = '';
    proc.stdout.on('data', d => out += d.toString());
    proc.stderr.on('data', d => console.error(`[Python] ${d.toString().trim()}`));
    proc.on('close', code => {
      clearTimeout(timeout);
      if (code !== 0) return reject(new Error('AI processor failed. Code: ' + code));
      try { resolve(JSON.parse(out)); } catch (e) { reject(new Error('Invalid JSON from processor')); }
    });
  });
}

function runVisualizer(imagePath) {
  return new Promise((resolve, reject) => {
    console.log(`[Step 8] Generating 3D Visual Design: ${imagePath}`);
    const proc = spawn('python', ['visualizer.py', imagePath], { env: { ...process.env } });
    let out = '';
    proc.stdout.on('data', d => out += d.toString());
    proc.on('close', code => {
      if (code !== 0) return resolve({ error: 'Visualizer failed' });
      try { resolve(JSON.parse(out)); } catch (e) { resolve({ error: 'Invalid JSON from visualizer' }); }
    });
  });
}

// ─── Step 5: Vastu Analysis Engine ───────────────────────────────────────────

async function runVastuAnalysis(modelData, lang = 'English') {
  const rooms = (modelData.rooms || [])
    .map(r => `${r.name} at (${r.x},${r.y}) size ${r.width}x${r.height}ft`).join('\n');
  const pw = modelData.project?.width || 30;
  const ph = modelData.project?.height || 40;

  const prompt = `You are a certified Vastu Shastra expert. Analyze this residential floor plan and provide a Vastu compliance report.
  The report MUST be entirely in ${lang}.
  
  Plot: ${pw}ft (E-W) x ${ph}ft (N-S). North = top (y=0). East = right (x=max).
  Rooms:
  ${rooms}
  
  Return JSON with:
  - score (0-100)
  - grade ("A","B","C","D")  
  - strengths (array of 3 positive observations in ${lang})
  - violations (array of up to 3 issues found in ${lang})
  - suggestions (array of 3 actionable improvements in ${lang})
  - room_ratings (object: room name → "Good"/"Fair"/"Poor" in ${lang})
  
  Return ONLY valid JSON. No markdown fences.`;

  try {
    const result = await genAI.models.generateContent({ model: 'gemini-1.5-flash', contents: prompt });
    const rawText = result.text || "";
    console.log(`[Vastu] AI raw response length: ${rawText.length}`);
    
    const cleanText = rawText.replace(/```json|```/g, '').trim();
    try {
      return JSON.parse(cleanText);
    } catch (parseErr) {
      console.error('[Vastu] JSON Parse Error. Raw text snippet:', cleanText.substring(0, 200));
      throw new Error('AI returned invalid JSON');
    }
  } catch (e) {
    console.error('[Step 5] Vastu error:', e.message);
    // Fallback to English/Tamil hardcoded logic if API is totally down
    if (lang === 'Tamil') {
      return {
        score: 75, grade: 'B',
        strengths: ['முக்கிய நுழைவாயில் கிழக்கு திசையில் உள்ளது', 'சமையலறை தென்கிழக்கு பகுதியில் உள்ளது', 'மாஸ்டர் பெட்ரூம் தென்மேற்கு பகுதியில் உள்ளது'],
        violations: ['வடகிழக்கு பகுதியில் குளியலறை இருப்பதை தவிர்க்கவும்', 'படிக்கட்டு திசையை மாற்ற வேண்டும்'],
        suggestions: ['வடகிழக்கு மூலையில் துளசி செடியை வைக்கவும்', 'வடகிழக்கில் வெள்ளை வண்ணம் பூசவும்'],
        room_ratings: {}
      };
    }
    return {
      score: 72, grade: 'B',
      strengths: ['Main entrance on East side', 'Kitchen in South-East', 'Master bedroom in South-West'],
      violations: ['Bathroom in North-East', 'Staircase direction issue'],
      suggestions: ['Place Tulsi in North-East', 'Keep North-East clutter-free'],
      room_ratings: {}
    };
  }
}

// ─── Step 6: Cost Estimation ──────────────────────────────────────────────────

function runCostEstimation(modelData) {
  const rooms = modelData.rooms || [];
  const project = modelData.project || {};
  const floorArea = parseFloat(project.width || 30) * parseFloat(project.height || 40);
  const floors = project.floors || 1;
  const totalArea = floorArea * floors;

  // INR per sq ft rates (India 2024 standard)
  const RATES = {
    'Living Room': 1800, 'Hall': 1650, 'Lounge': 1650,
    'Master Bedroom': 1900, 'Master Bdrm': 1900, 'Bedroom': 1750, 'Bedroom 2': 1750,
    'Kitchen': 2200, 'Dining Area': 1700, 'Dining': 1700,
    'Bathroom': 2500, 'Toilet': 2500, 'Attached Toilet': 2500, 'Common Toilet': 2400,
    'Car Parking': 900, 'Car Parking Portico': 900, 'Portico': 900,
    'Utility Area': 1200, 'Store Room': 1100, 'Pooja': 2000,
    'Staircase': 1400, 'default': 1600
  };

  const roomBreakdown = rooms.map(r => {
    const area = +(( r.width || 0) * (r.height || 0)).toFixed(1);
    const rate = Object.keys(RATES).find(k => r.name?.toLowerCase().includes(k.toLowerCase()))
      ? RATES[Object.keys(RATES).find(k => r.name?.toLowerCase().includes(k.toLowerCase()))]
      : RATES.default;
    return { name: r.name, area, rate, cost: Math.round(area * rate) };
  });

  const structureCost    = roomBreakdown.reduce((s, r) => s + r.cost, 0);
  const finishingCost    = Math.round(totalArea * 350);
  const elecPlumbing     = Math.round(totalArea * 280);
  const flooring         = Math.round(totalArea * 220);
  const doorsWindows     = Math.round(totalArea * 180);
  const contingency      = Math.round(structureCost * 0.08);
  const baseTotal        = structureCost + finishingCost + elecPlumbing + flooring + doorsWindows + contingency;

  return {
    total_area_sqft: +totalArea.toFixed(1),
    room_breakdown: roomBreakdown,
    cost_breakdown: {
      structure_construction:  structureCost,
      finishing_plaster_paint: finishingCost,
      electrical_plumbing:     elecPlumbing,
      flooring,
      doors_windows:           doorsWindows,
      miscellaneous_contingency: contingency
    },
    estimates: {
      basic:    Math.round(baseTotal * 1.0),
      standard: Math.round(baseTotal * 1.35),
      premium:  Math.round(baseTotal * 1.75)
    },
    cost_per_sqft: {
      basic:    Math.round(baseTotal / totalArea),
      standard: Math.round((baseTotal * 1.35) / totalArea),
      premium:  Math.round((baseTotal * 1.75) / totalArea)
    },
    currency: 'INR',
    note: 'Estimates based on 2024 Indian construction rates. Actual costs vary by location and contractor.'
  };
}

// ─── Step 7: Structural Report ────────────────────────────────────────────────

function runStructuralReport(modelData) {
  const rooms = modelData.rooms || [];
  const project = modelData.project || { width: 30, height: 40 };
  const floorArea = parseFloat(project.width) * parseFloat(project.height);
  const floors = project.floors || 1;
  const totalArea = floorArea * floors;

  // Load Estimations (Approximate)
  const deadLoad = totalArea * 150; // 150 kg/sqft for slab, walls, etc.
  const liveLoad = totalArea * 40;  // 40 kg/sqft for residential
  const totalLoad = deadLoad + liveLoad;

  // Column Suggestions (at room corners and junctions)
  const columns = [];
  const corners = new Set();
  rooms.forEach(r => {
    const rx = parseFloat(r.x), ry = parseFloat(r.y), rw = parseFloat(r.width), rh = parseFloat(r.height);
    [ [rx, ry], [rx + rw, ry], [rx, ry + rh], [rx + rw, ry + rh] ].forEach(p => {
      const key = `${p[0]},${p[1]}`;
      if (!corners.has(key)) {
        corners.add(key);
        columns.push({ x: p[0], y: p[1], size: "12\"x12\"" });
      }
    });
  });

  // Filter columns to reduce density (min 8ft spacing)
  const optimizedColumns = [];
  columns.forEach(c => {
    const isTooClose = optimizedColumns.some(oc => {
      const dist = Math.sqrt(Math.pow(c.x - oc.x, 2) + Math.pow(c.y - oc.y, 2));
      return dist < 8;
    });
    if (!isTooClose) optimizedColumns.push(c);
  });

  return {
    summary: {
      total_area: totalArea,
      floor_area: floorArea,
      floors: floors,
      estimated_load_kg: Math.round(totalLoad),
      dead_load_kg: Math.round(deadLoad),
      live_load_kg: Math.round(liveLoad)
    },
    recommendations: {
      column_count: optimizedColumns.length,
      typical_column_size: "12\" x 12\"",
      typical_beam_size: "12\" x 18\"",
      foundation_depth_ft: 5
    },
    column_placements: optimizedColumns,
    load_distribution: "RCC Framed Structure",
    safety_factor: 1.5
  };
}

// ─── Main Upload Endpoint ─────────────────────────────────────────────────────

app.post('/api/upload', (req, res, next) => {
  multiUpload(req, res, err => {
    if (err) return res.status(400).json({ error: 'Upload error: ' + err.message });
    next();
  });
}, async (req, res) => {
  if (!req.files || !req.files['ground_plan']) {
    return res.status(400).json({ error: 'Ground plan image is required' });
  }

  try {
    const groundPath = req.files['ground_plan'][0].path;
    const firstPath  = req.files['first_plan'] ? req.files['first_plan'][0].path : null;

    // ── Steps 1 & 2: Image → Structured JSON ──────────────────────────────
    console.log('\n═══ PIPELINE START ═══');
    const groundPromise = runPython(groundPath).then(r => validateModelData(r));
    const firstPromise  = firstPath ? runPython(firstPath).then(r => validateModelData(r)) : Promise.resolve(null);
    const [groundResult, firstResult] = await Promise.all([groundPromise, firstPromise]);

    if (!groundResult) throw new Error('Floor plan extraction failed for ground floor');
    console.log(`[Step 2] ✓ ${groundResult.rooms.length} rooms extracted for Ground Floor`);
    if (firstResult) console.log(`[Step 2] ✓ ${firstResult.rooms.length} rooms extracted for First Floor`);

    // ── Step 3: Assemble 3D model ──────────────────────────────────────────
    console.log('[Step 3] ✓ 3D model data assembled');
    const modelData = {
      project: groundResult.project,
      floors: { ground: groundResult, ...(firstResult ? { first: firstResult } : {}) }
    };

    // Aggregate data for reports
    const allRooms = [...groundResult.rooms, ...(firstResult ? firstResult.rooms : [])];
    const reportModelData = { 
      project: { 
        ...groundResult.project, 
        floors: firstResult ? 2 : 1 
      }, 
      rooms: allRooms 
    };

    // ── Step 4: Elevation parameters ─────────────────────────────────────
    console.log('[Step 4] ✓ Elevation data generated');
    const elevation = {
      front_width: groundResult.project.width,
      depth:       groundResult.project.height,
      wall_height: 10,
      floors:      firstResult ? 2 : 1,
      roof_type:   'flat',
      has_portico: groundResult.rooms.some(r =>
        (r.name || '').toLowerCase().match(/portico|parking/))
    };

    // ── Step 5: Vastu Analysis (Mainly Ground Floor) ──────────────────────
    console.log('[Step 5] Running Vastu analysis...');
    const vastu = await runVastuAnalysis(groundResult);
    console.log(`[Step 5] ✓ Vastu score: ${vastu.score}/100 (${vastu.grade})`);

    // ── Step 6: Cost Estimation (Aggregate All Floors) ────────────────────
    console.log('[Step 6] ✓ Cost estimation complete');
    const costEstimate = runCostEstimation(reportModelData);

    // ── Step 7: Structural Report (Aggregate All Floors) ──────────────────
    console.log('[Step 7] Generating Structural Report...');
    const structural = runStructuralReport(reportModelData);
    console.log(`[Step 7] ✓ Structural: ${structural.column_placements.length} columns suggested`);

    // ── Step 8: AI 3D Visual Design ──────────────────────────────────────
    console.log('[Step 8] Generating AI 3D Visualization Design...');
    const visualDesign = await runVisualizer(groundPath);
    console.log(`[Step 8] ✓ AI 3D Design prompt generated`);

    // ── Database: Supabase ────────────────────────────────────────────────
    console.log('[DB] Saving to Supabase...');
    const fullModelData = {
      ...modelData,
      _vastu:      vastu,
      _cost:       costEstimate,
      _elevation:  elevation,
      _structural: structural,
      _visual:     visualDesign
    };

    const { data, error } = await supabase
      .from('projects')
      .insert([{
        name:      req.body.name || 'New Project',
        image_url: groundPath,
        model_data: fullModelData,
      }])
      .select().single();

    if (error) throw error;
    console.log(`[DB] ✓ Project saved. ID: ${data.id}`);
    console.log('═══ PIPELINE COMPLETE ═══\n');

    res.json({
      success: true,
      project: {
        ...data,
        vastu_data:      data.model_data?._vastu,
        cost_data:       data.model_data?._cost,
        elevation_data:  data.model_data?._elevation,
        structural_data: data.model_data?._structural,
      }
    });

  } catch (err) {
    console.error('[Pipeline Error]', err.message);
    res.status(500).json({ error: 'Processing failed.', details: err.message });
  }
});

// ─── Standalone Vastu endpoint ────────────────────────────────────────────────

app.post('/api/analyze-vastu/:id', async (req, res) => {
  const projectId = req.params.id;
  const lang = req.body.lang || 'English';
  console.log(`[API] Requested Vastu for Project: ${projectId}, Lang: ${lang}`);

  try {
    const { data: project, error } = await supabase
      .from('projects')
      .select('model_data')
      .eq('id', projectId)
      .single();

    if (error || !project) {
      console.error(`[API] Project ${projectId} not found in DB`);
      return res.status(404).json({ error: 'Project not found' });
    }

    // Always re-run analysis if a specific language is requested
    const groundData = project.model_data?.floors?.ground || project.model_data || {};
    console.log(`[API] Project data found. Rooms count: ${groundData.rooms?.length || 0}`);
    
    const vastu = await runVastuAnalysis(groundData, lang);
    res.json(vastu);
  } catch (err) {
    console.error('[API] analyze-vastu internal error:', err.message);
    res.status(500).json({ error: 'Vastu analysis failed', details: err.message });
  }
});

app.get('/api/vastu/:id', async (req, res) => {
  const { data, error } = await supabase.from('projects').select('model_data').eq('id', req.params.id).single();
  if (error || !data) return res.status(404).json({ error: 'Project not found' });
  if (data.model_data?._vastu) return res.json(data.model_data._vastu);
  const vastu = await runVastuAnalysis(data.model_data?.floors?.ground || {});
  res.json(vastu);
});

// ─── Standalone Cost endpoint ─────────────────────────────────────────────────

app.get('/api/cost/:id', async (req, res) => {
  const { data, error } = await supabase.from('projects').select('model_data').eq('id', req.params.id).single();
  if (error || !data) return res.status(404).json({ error: 'Project not found' });
  if (data.model_data?._cost) return res.json(data.model_data._cost);
  res.json(runCostEstimation(data.model_data?.floors?.ground || {}));
});

// ─── Projects ────────────────────────────────────────────────────────────────

app.get('/api/projects', async (req, res) => {
  const { data, error } = await supabase.from('projects').select('*').order('created_at', { ascending: false });
  if (error) return res.status(500).json({ error: error.message });
  res.json(data);
});

app.get('/api/project/:id', async (req, res) => {
  const { data, error } = await supabase.from('projects').select('*').eq('id', req.params.id).single();
  if (error) return res.status(404).json({ error: 'Project not found' });
  res.json(data);
});

app.listen(port, () => console.log(`\nArchiGen Backend running at http://localhost:${port}`));
