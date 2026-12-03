# Transcribed from the 12 pattern instruction PDFs. Inches for body/finished
# measurements; yards + meters for yardage. Lists are aligned to each pattern's size list.

HOME = 'Print at home (A4/US Letter)'
A0 = 'Copy shop (A0)'
US36 = 'Copy shop (US 36" wide)'

def rep(*pairs):
    """rep((v, n), ...) -> expanded list"""
    out = []
    for v, n in pairs:
        out += [v] * n
    return out

def step(start, n, inc):
    return [round(start + i * inc, 3) for i in range(n)]

P = []

# ---------------------------------------------------------------- Reggie
S = ['0','2','4','6','8','10','12','14','16','18','20','22','24','26']
P.append(dict(
    key='reggie', short='Reggie', name='Reggie Wrap Dress', designer='Seamwork',
    category='Dresses', difficulty=None, garment_type='Wrap dress', formats=[],
    raw='Main fabric: lightweight to medium weight fabrics such as lawn, voile, shirting, linen, and double gauze. Supplies: 1 yard of lightweight fusible interfacing.',
    sizes=[(s, None, b, w, h) for s, b, w, h in zip(S,
        [33,34,35,36,37,38.5,40,42,44,46,48,50,52,54],
        [25,26,27,28,29,30.5,32,34,36,39,41,43,45,47],
        [35,36,37,38,39,40.5,42,44,46,49,51,53,55,57])],
    views=[('A', 'View A', dict(sleeve_type='Short, gathered into cuff', neckline='Wrap V-neck', closure_type='Wrap with side tie', pockets='None'),
            [('reggie-a-flats.png','line drawing'),('reggie-a-inside.png','detail')])],
    finished={'A': dict(bust=[36,37,38,39,40,41,43,45,47,50,52,54,56,58],
                        waist=[33.5,34.5,35.5,36.5,37.5,39,41,42,44,49,51,53,56,57],
                        hip=[57,58,59,60,61,63,64,66,68,71,73,75,77,79],
                        hem_circumference=[67,68,69,70,71,73,74,76,78,75,77,78,80,82],
                        length=[34.75,35.25,35.75,36.25,36.75,37.25,37.75,38.25,38.75,37,37.25,37.5,38.25,37.5])},
    reqs=[dict(role='Main fabric', structure='Woven', weight_cat_min='light', weight_cat_max='medium',
               stretch_required=False, extra_for_matching=True,
               notes='Layouts are nondirectional; buy extra for napped or printed fabrics.',
               recs=[('Lawn','lawn',None),('Voile','voile',None),('Shirting','shirting',None),('Linen',None,'Linen'),('Double gauze','double gauze','Cotton')]),
          dict(role='Interfacing', structure='Nonwoven', weight_cat_min='light', weight_cat_max='light',
               notes='Lightweight fusible interfacing.', recs=[('Lightweight fusible interfacing','fusible interfacing',None)])],
    qty=[('Main fabric','A',45,[3.75,3.75,3.75,3.875,3.875,4,4,4,4,4.125,4.125,4.25,4.25,4.375],[3.4,3.4,3.4,3.6,3.6,3.7,3.7,3.7,3.7,3.8,3.8,3.9,3.9,4]),
         ('Main fabric','A',60,rep((3.375,4),(3.5,5),(3.75,3),(3.875,2)),rep((3.1,4),(3.2,5),(3.4,3),(3.6,2))),
         ('Interfacing','A',None,rep((1,14)),rep((0.91,14)))],
))

# ---------------------------------------------------------------- Quince
bws = [48.5,49.5,50.5,51.5,52.5,54.25,55.875,57.875,59.875,64,66,68,70,72]
P.append(dict(
    key='quince', short='Quince', name='Quince Day Robe', designer='Seamwork',
    category='Outerwear', difficulty=None, garment_type='Robe / duster', formats=[HOME],
    raw='Main fabric: lightweight to medium weight woven fabrics such as linen, linen blends, lawn, voile, rayon challis, silk, rayon crepe, or silk georgette.',
    sizes=[(s, None, b, w, h) for s, b, w, h in zip(S,
        [33,34,35,36,37,38.5,40,42,44,46,48,50,52,54],
        [25,26,27,28,29,30.5,32,34,36,39,41,43,45,47],
        [35,36,37,38,39,40.5,42,44,46,50,52,54,56,58])],
    views=[('V1', 'Version 1 (duster)', dict(sleeve_type='Elbow, wide', neckline='Open front with band', closure_type='Waist tie', pockets='Patch pockets'),
            [('quince-v1-flats.png','line drawing')]),
           ('V2', 'Version 2 (jacket)', dict(sleeve_type='Elbow, wide', neckline='Open front with band', closure_type='Waist tie', pockets='Patch pockets'),
            [('quince-v2-flats.png','line drawing')])],
    finished={'V1': dict(bust=bws, waist=bws, hem_circumference=bws,
                         length=[38.25,38.75,39.25,39.75,40.25,40.75,41.25,41.75,42.25,43.75,44.25,44.75,45.25,45.75]),
              'V2': dict(bust=bws, waist=bws, hem_circumference=bws,
                         length=[27.5,27.75,28,28.25,28.5,28.75,29,29.25,29.5,29.25,29.5,29.75,30,30.25])},
    reqs=[dict(role='Main fabric', structure='Woven', weight_cat_min='light', weight_cat_max='medium',
               stretch_required=False, extra_for_matching=True,
               notes='Pattern lists one combined bust/waist/sweep finished measurement. Layouts are nondirectional.',
               recs=[('Linen',None,'Linen'),('Linen blend',None,'Linen'),('Lawn','lawn',None),('Voile','voile',None),
                     ('Rayon challis','challis','Rayon/viscose'),('Silk',None,'Silk'),('Rayon crepe','crepe','Rayon/viscose'),('Silk georgette','georgette','Silk')])],
    qty=[('Main fabric','V1',45,[3.5,3.625,3.625,3.625,3.625,3.75,3.75,4.125,4.125,4.125,4.25,4.25,4.25,4.25],[3.2,3.3,3.3,3.3,3.3,3.4,3.4,3.8,3.8,3.8,3.9,3.9,3.9,3.9]),
         ('Main fabric','V1',60,rep((2.625,4),(2.75,3),(3.875,4),(4,3)),rep((2.4,4),(2.5,3),(3.6,4),(3.7,3))),
         ('Main fabric','V2',45,[3,3,3,3,3.125,3.125,3.125,3.25,3.375,3.375,3.375,3.375,3.5,3.5],[2.7,2.7,2.7,2.7,2.9,2.9,2.9,3,3.1,3.1,3.1,3.1,3.2,3.2]),
         ('Main fabric','V2',60,[2.125,2.125,2.25,2.25,2.25,2.25,2.25,3,3,3.125,3.125,3.125,3.125,3.25],[2,2,2.1,2.1,2.1,2.1,2.1,2.7,2.7,2.9,2.9,2.9,2.9,3])],
))

# ---------------------------------------------------------------- Mile End
S1 = ['0','2','4','6','8','10','12','14','16','18','20']
S2 = ['14','16','18','20','22','24','26','28','30','32']
me_sizes = [(f'{s} (0-20)', hb, b, w, h) for s, hb, b, w, h in zip(S1,
                [29,30,31,32,33,34.5,36,38,40,42,44], [31,32,33,34,35,36.5,38,40,42,44,46],
                [24,25,26,27,28,29.5,31,33,35,37,39], [33,34,35,36,37,38.5,40,42,44,46,48])] + \
           [(f'{s} (14-32)', hb, b, w, h) for s, hb, b, w, h in zip(S2,
                step(38,10,2), step(42,10,2), step(35,10,2), step(45,10,2))]
me_fin = dict(bust=[41.8,42.8,43.8,44.8,45.8,47.3,48.8,50.8,52.8,54.8,56.8] + step(51.3,10,2),
              waist=[41.5,42.5,43.5,44.5,45.5,47,48.5,50.5,52.5,54.5,56.5] + [51.3,53.3,55,57.3,59.3,61.3,63.3,65.3,67.3,69.3],
              sleeve_length=[27.5,27.7,27.9,28.1,28.3,28.5,28.7,29.1,29.4,29.7,30] + [28.8,29.1,29.4,29.7,30,30.3,30.6,30.9,31.2,31.5],
              bicep=[14.2,14.6,15,15.5,16,16.7,17.5,18.4,19.3,20.2,21.1] + [18.1,18.9,19.8,20.7,21.6,22.5,23.4,24.3,25.1,26],
              length=[20,20.3,20.5,20.8,21,21.3,21.5,21.8,22,22.3,22.5] + [22.2,22.6,23,23.3,23.7,24.1,24.5,24.8,25.2,25.6])
me_ab_y = rep((1.5,5),(1.75,3),(2,3)) + rep((1.75,3),(2,7))
me_ab_m = rep((1.4,5),(1.6,3),(1.85,3)) + rep((1.6,3),(1.85,7))
me_c_y = rep((1.75,5),(2,3),(2.25,3)) + rep((2.25,5),(2.5,2),(2.75,3))
me_c_m = rep((1.6,5),(1.85,3),(2,3)) + rep((2,5),(2.3,2),(2.5,3))
P.append(dict(
    key='mileend', short='Mile End', name='Mile End Sweatshirt', designer='Closet Core Patterns',
    category='Tops', difficulty=None, garment_type='Sweatshirt / hoodie', formats=[HOME],
    raw='Choose thicker knit fabrics like cotton fleece, polar fleece, French terry, ponte, and double knits with at least 15% crosswise stretch. Optional: .25 yd (.25 m) contrast fabric for View B gathered band.',
    sizes=me_sizes,
    views=[('A','View A (crewneck)', dict(sleeve_type='Long, cuffed', neckline='Crew neck with band', closure_type='Pullover', pockets='None'), [('mileend-a-flats.png','line drawing')]),
           ('B','View B (crewneck with gathered band)', dict(sleeve_type='Long, cuffed', neckline='Crew neck with band', closure_type='Pullover', pockets='None'), [('mileend-b-flats.png','line drawing')]),
           ('C','View C (hoodie with pocket)', dict(sleeve_type='Long, cuffed', neckline='Hood with crossover neckline', closure_type='Pullover', pockets='Kangaroo pocket'), [('mileend-c-flats.png','line drawing')])],
    finished={'A': me_fin, 'B': me_fin, 'C': me_fin},
    reqs=[dict(role='Main fabric', structure='Knit', weight_cat_min='medium', weight_cat_max='heavy',
               stretch_required=True, min_stretch_perc=15, stretch_direction='crosswise',
               notes='Stable knits with little stretch: substitute ribbing for neckband and cuffs.',
               recs=[('Cotton fleece','fleece','Cotton'),('Polar fleece','fleece','Polyester'),('French terry','French terry',None),('Ponte','ponte',None),('Double knit','double knit',None)]),
          dict(role='Contrast', structure='Knit', weight_cat_min='medium', weight_cat_max='heavy', stretch_required=True,
               notes='Optional, View B gathered band only; may substitute main fabric.', recs=[])],
    qty=[('Main fabric','A',58,me_ab_y,me_ab_m), ('Main fabric','B',58,me_ab_y,me_ab_m), ('Main fabric','C',58,me_c_y,me_c_m),
         ('Contrast','B',None,rep((0.25,21)),rep((0.25,21)))],
))

# ---------------------------------------------------------------- Belle (sizes 4-16 owned)
SB = ['4','6','8','10','12','14','16']
P.append(dict(
    key='belle', short='Belle', name='Belle Woven Dress', designer='Style Arc',
    category='Dresses', difficulty='Intermediate', garment_type='Button-front maxi dress', formats=[],
    raw='Fabric suggestion: rayon, silk, crepe. Main fabric estimate cut on the open. Fuse estimate 25 cm / 10" of 90 cm / 36" interfacing.',
    sizes=[(s, None, b, w, h) for s, b, w, h in zip(SB,
        [30.375,32.25,34.25,36.25,38.25,40.125,42.125],[23.625,25.625,27.5,29.5,31.5,33.5,35.375],[32.625,34.625,36.625,38.625,40.5,42.5,44.5])],
    views=[('A','View A', dict(sleeve_type='Three-quarter, shirred puff', neckline='V-neck', closure_type='Button front', pockets='Side inseam pockets'), [('belle-a-flats.png','line drawing')])],
    finished={'A': dict(bust=[39.75,41.75,43.75,45.625,47.625,49.625,51.625], waist=[25.625,27.5,29.5,31.5,33.5,35.375,37.375],
                        hip=[53.125,55.125,57.125,59,61,63,65], shoulder=[13.5,14,14.5,15,15.375,15.875,16.375],
                        sleeve_length=[19,19.25,19.5,19.625,19.875,20.125,20.375], hem_circumference=[76,78,79.875,81.875,83.875,85.875,87.75])},
    reqs=[dict(role='Main fabric', structure='Woven', stretch_required=False,
               notes='Body measurements from the Style Arc website size chart.',
               recs=[('Rayon',None,'Rayon/viscose'),('Silk',None,'Silk'),('Crepe','crepe',None)]),
          dict(role='Interfacing', structure='Nonwoven', notes='"Fuse" estimate on 36" / 90 cm interfacing.',
               recs=[('Fusible interfacing','fusible interfacing',None)])],
    qty=[('Main fabric','A',58,rep((3.5,7)),rep((3.3,7))), ('Interfacing','A',36,rep((0.28,7)),rep((0.25,7)))],
))

# ---------------------------------------------------------------- Genra (lettered sizes only)
G = ['XS (DD 0)','S (DD 4)','M (DD 8)','L (DD 12)','XL (DD 16)','XXL (DD 20)','1X (JJ 16)','2X (JJ 20)','3X (JJ 24)','4X (JJ 28)','5X (JJ 32)']
g_common = dict(bust=[42,44.5,46.5,48.5,51.5,55.5,54.5,58.5,63,68.75,74.5],
                hem_circumference=[43.25,45.75,47.5,49.75,52.75,56.75,55.5,59.5,64,69.75,75.5],
                sleeve_length=[20.625,20.625,20.625,20.75,20.75,20.875,21.5,21.625,21.625,21.75,21.875],
                bicep=[18.25,19,19.75,20.5,21.375,22.125,23.25,24.5,26.125,28.5,30.75])
P.append(dict(
    key='genra', short='Genra', name='Genra Shirt', designer='Daughter Judy',
    category='Tops', difficulty='Advanced Beginner', garment_type='Button-up shirt / shirtdress', formats=[HOME],
    raw='For best results choose a woven fabric; shirting/poplin/twill for an everyday look or silk/viscose/cupro for a slinkier look. Light weight interfacing 1/2 yd (optional).',
    sizes=[(s, hb, b, w, h) for s, hb, b, w, h in zip(G,
        [30.5,33,35,37,40,44,38,42,46,50,54],[32.5,35,37,39,42,46,42,46,50,54,58],
        [25.5,28,30,32,35,39,37,41,45,49.5,54],[35.5,38,40,42,45,49,45.5,49.5,54,59,64])],
    views=[('A','View A (shirt)', dict(sleeve_type='Long, cuffed, drop shoulder', neckline='Deep V with notched collar', closure_type='Button front', pockets='None'), [('genra-a-flats.png','line drawing')]),
           ('B','View B (dress)', dict(sleeve_type='Long, cuffed, drop shoulder', neckline='Deep V with notched collar', closure_type='Button front', pockets='None'), [('genra-b-flats.png','line drawing')])],
    finished={'A': dict(g_common, length=[27.75,28,28.25,28.5,28.75,29,29.75,30,30.25,30.5,30.75]),
              'B': dict(g_common, length=[50.25,50.5,50.75,51,51.25,51.5,52.25,52.5,52.75,53,53.25])},
    reqs=[dict(role='Main fabric', structure='Woven', weight_cat_min='light', weight_cat_max='medium', stretch_required=False, extra_for_matching=True,
               notes='Add yardage for heavy naps, directional prints, plaids and high-shrink natural fibers.',
               recs=[('Shirting','shirting',None),('Poplin','poplin',None),('Twill','twill',None),('Silk',None,'Silk'),('Viscose',None,'Rayon/viscose'),('Cupro',None,'Cupro')]),
          dict(role='Interfacing', structure='Nonwoven', weight_cat_min='light', weight_cat_max='light', notes='Optional.',
               recs=[('Lightweight fusible interfacing','fusible interfacing',None)])],
    qty=[('Main fabric','A',45,[2.625,2.625,2.625,2.875,2.875,2.875,3,3,4,4,4],[2.4,2.4,2.4,2.6,2.6,2.6,2.7,2.7,3.7,3.7,3.7]),
         ('Main fabric','A',58,[2,2,2,2,2,2,2.25,2.25,2.875,2.875,2.875],[1.8,1.8,1.8,1.8,1.8,1.8,2.1,2.1,2.6,2.6,2.6]),
         ('Main fabric','B',45,[3.5,3.5,3.5,4.375,4.375,4.375,4.375,4.375,5.25,5.25,5.25],[3.2,3.2,3.2,4,4,4,4,4,4.8,4.8,4.8]),
         ('Main fabric','B',58,[2.5,2.5,2.5,3.375,3.375,3.375,3.25,3.25,4.5,4.5,4.5],[2.3,2.3,2.3,3.1,3.1,3.1,3,3,4.1,4.1,4.1]),
         ('Interfacing','A',None,rep((0.5,11)),rep((0.46,11))), ('Interfacing','B',None,rep((0.5,11)),rep((0.46,11)))],
))

# ---------------------------------------------------------------- Worship
W = [f'{s} DD' for s in S1] + [f'{s} JJ' for s in ['16','18','20','22','24','26','28','30','32','34']]
w_fin = dict(waist=[26.25,27.75,28.75,29.75,30.75,31.75,32.75,34.25,35.75,37.75,39.75,38.375,40.5,42.5,44.5,46.5,48.5,50.75,53,55.125,57.375],
             hip=[36,37.5,38.5,39.5,40.5,41.5,42.5,44,45.5,47.5,49.5,46.375,48.25,50.25,52.375,54.5,57,59.375,61.875,64.25,66.75],
             front_rise=[8.625,8.75,8.875,9,9.25,9.375,9.5,9.625,9.875,10.125,10.25,9.5,9.75,10,10.25,10.5,10.75,11,11.125,11.375,11.625],
             back_rise=[13,13.25,13.375,13.5,13.75,14,14.125,14.375,14.625,14.875,15.125,14.125,14.5,14.75,15,15.25,15.5,15.875,16.25,16.5,16.875],
             thigh=[21.625,22.625,23.375,24,24.5,25.25,25.875,26.875,27.875,29.25,30.5,27.75,29.125,30.375,31.75,33.125,34.625,36.125,37.75,39.25,40.75],
             inseam=rep((29,11),(29.25,6),(29.375,2),(29.5,2)))
w30y = rep((2.75,4),(3.75,3),(4.5,4)) + rep((4.5,6),(4.75,4)); w30m = rep((2.5,4),(3.4,3),(4.1,4)) + rep((4.1,6),(4.3,4))
w58y = rep((1.5,4),(2,3),(2.25,4)) + rep((2.25,6),(2.375,4)); w58m = rep((1.4,4),(1.8,3),(2.1,4)) + rep((2.1,6),(2.2,4))
P.append(dict(
    key='worship', short='Worship', name='Worship Jeans', designer='Daughter Judy',
    category='Bottoms', difficulty='Intermediate', garment_type='Jeans', formats=[HOME],
    raw='Created for heavier weight (at least 12oz) non-stretch fabric; denim/twill/canvas, etc. Notions: light weight interfacing 1/2 yd, pocket lining 1/2 yd.',
    sizes=[(s, None, None, w, h) for s, w, h in zip(W,
        [25.5,27,28,29,30,31,32,33.5,35,37,39,37,39,41,43,45,47.25,49.5,51.75,54,56.25],
        [35.5,37,38,39,40,41,42,43.5,45,47,49,45.5,47.5,49.5,51.75,54,56.5,59,61.5,64,66.5])],
    views=[('A','View A (straight leg)', dict(pant_cut='Straight', closure_type='Zip fly with button', pockets='Five-pocket'), [('worship-a-flats.png','line drawing')]),
           ('B','View B (flare leg)', dict(pant_cut='Flare', closure_type='Zip fly with button', pockets='Five-pocket'), [('worship-b-flats.png','line drawing')])],
    finished={'A': dict(w_fin, leg_opening=step(12.5,11,0.5) + [17.125,17.875,18.625,19.375,20.125,20.875,21.625,22.375,23.125,23.875]),
              'B': dict(w_fin, leg_opening=step(20.25,11,0.5) + step(24.75,10,0.75))},
    reqs=[dict(role='Main fabric', structure='Woven', weight_cat_min='heavy', weight_cat_max='heavy', weight_oz_min=12, weight_unit='oz/yd²',
               stretch_required=False, non_stretch_required=True, extra_for_matching=True,
               notes='Rigid denim relaxes with wear; size down if using a lighter weight.',
               recs=[('Denim','denim','Cotton'),('Twill','twill',None),('Canvas','canvas',None)]),
          dict(role='Interfacing', structure='Nonwoven', weight_cat_min='light', weight_cat_max='light', notes='Waistband interfacing is optional.',
               recs=[('Lightweight fusible interfacing','fusible interfacing',None)]),
          dict(role='Pocketing', structure='Woven', weight_cat_min='light', weight_cat_max='medium', notes='Pocket lining.', recs=[])],
    qty=[('Main fabric','A',30,w30y,w30m), ('Main fabric','A',58,w58y,w58m), ('Main fabric','B',30,w30y,w30m), ('Main fabric','B',58,w58y,w58m),
         ('Interfacing','A',None,rep((0.5,21)),rep((0.46,21))), ('Interfacing','B',None,rep((0.5,21)),rep((0.46,21))),
         ('Pocketing','A',None,rep((0.5,21)),rep((0.46,21))), ('Pocketing','B',None,rep((0.5,21)),rep((0.46,21)))],
))

# ---------------------------------------------------------------- Peppermint Wrap Skirt
WS = list('ABCDEFGHIJ')
wr_waist = [24,26,28,29.875,31.875,33.875,36.75,39.75,42.75,45.625]
P.append(dict(
    key='wrap', short='Peppermint Wrap Skirt', name='Peppermint Wrap Skirt', designer='In the Folds (Peppermint Magazine)',
    category='Bottoms', difficulty='Beginner', garment_type='Wrap skirt', formats=[HOME, A0],
    raw='For a soft silhouette: lightweight cotton, linen, viscose/rayon or silk. For a more structured silhouette: mid to heavy-weight fabrics such as cotton drill, linen, denim or wool. Optional small piece of lightweight iron-on fusing.',
    sizes=[(s, None, None, w, h) for s, w, h in zip(WS, wr_waist, [33,35,37,39,41,42.875,45.75,48.875,51.75,54.75])],
    views=[('A','View A', dict(closure_type='Wrap with waist tie', pockets='None'), [('wrap-a-flats.png','line drawing')])],
    finished={'A': dict(waist=wr_waist, hip=[34.875,36.75,38.75,40.75,42.75,44.625,47.625,50.625,53.5,56.5],
                        length=[30.5,30.75,30.875,31.125,31.25,31.5,31.75,31.875,32.125,32.25])},
    reqs=[dict(role='Main fabric', structure='Woven', weight_cat_min='light', weight_cat_max='heavy', stretch_required=False, extra_for_matching=True,
               notes='Directional prints and lengthening need extra fabric.',
               recs=[('Lightweight cotton',None,'Cotton'),('Linen',None,'Linen'),('Viscose/rayon',None,'Rayon/viscose'),('Silk',None,'Silk'),
                     ('Cotton drill','drill','Cotton'),('Denim','denim','Cotton'),('Wool',None,'Wool')]),
          dict(role='Interfacing', structure='Nonwoven', notes='Optional 1" x 3" scrap for the tie buttonhole; no yardage listed.',
               recs=[('Lightweight fusible interfacing','fusible interfacing',None)])],
    qty=[('Main fabric','A',45,[2.1,2.3,2.4,2.5,2.8,2.9,3,3,3,3],[1.9,2.1,2.2,2.3,2.5,2.6,2.7,2.7,2.7,2.7]),
         ('Main fabric','A',60,[1.9,1.9,1.9,2,2,2,2,2.1,2.4,2.7],[1.7,1.7,1.7,1.8,1.8,1.8,1.8,1.9,2.2,2.4])],
))

# ---------------------------------------------------------------- Jasika
j_fin = dict(bust=[35,36,37,38,39,40.5,42,44,46,48,50], waist=[30.5,31.5,32.5,33.5,34.5,36,37.5,39.5,41.5,43.5,45.5],
             hip=[36.25,37.25,38.25,39.25,40.25,41.75,43.25,45.25,47.25,49.25,51.25],
             shoulder=[14.75,15,15.25,15.5,15.75,16,16.375,16.75,17.25,17.75,18.25],
             bicep=[11.5,11.875,12.25,12.625,13,13.5,14,14.5,15,15.75,16.25],
             sleeve_length=[23.75,23.875,24,24.125,24.25,24.375,24.5,24.625,24.75,24.875,25],
             length=[26.5,26.75,27,27.125,27.25,27.5,27.7,27.875,28,28.25,28.4])
jq = []
for v in ['A','B']:
    jq += [('Main fabric',v,45,rep((2.5,5),(2.75,3),(3,3)),rep((2.3,5),(2.5,3),(2.75,3))),
           ('Main fabric',v,58,rep((1.75,5),(2,3),(2.25,3)),rep((1.6,5),(1.85,3),(2,3))),
           ('Lining',v,45,rep((1.5,5),(2.25,6)),rep((1.4,5),(2,6))),
           ('Lining',v,58,rep((1.5,8),(1.75,3)),rep((1.4,8),(1.6,3))),
           ('Pocketing',v,None,rep((0.25,11)),rep((0.25,11))),
           ('Weft interfacing',v,None,rep((1.5,11)),rep((1.4,11))),
           ('Knit interfacing',v,None,rep((1,11)),rep((0.8,11))),
           ('Horsehair canvas',v,None,rep((0.25,11)),rep((0.25,11)))]
P.append(dict(
    key='jasika', short='Jasika', name='Jasika Blazer', designer='Closet Core Patterns',
    category='Outerwear', difficulty=None, garment_type='Tailored blazer', formats=[HOME],
    raw='Jacket body: medium to heavy weight suitings or lightweight coatings with surface texture such as wool melton, wool flannel, crepe and tweed; velvet and medium-heavy cotton and linen may also be used. Lining: rayon bemberg, charmeuse, crepe de chine. Pockets: sturdy cotton like shirting, quilting cotton or muslin (1/4 yd). Interfacing: weft (1.5 yd), knit (1 yd), horsehair canvas (1/4 yd).',
    sizes=[(s, None, b, w, h) for s, b, w, h in zip(S1, [31,32,33,34,35,36.5,38,40,42,44,46],[24,25,26,27,28,29.5,31,33,35,37,39],[33,34,35,36,37,38.5,40,42,44,46,48])],
    views=[('A','View A (flap pockets)', dict(sleeve_type='Long, two-piece', neckline='Notched lapel collar', closure_type='Single button', pockets='Flap welt pockets, chest welt'),
            [('jasika-a-flats.png','line drawing'),('jasika-back-flats.png','line drawing')]),
           ('B','View B (welt pockets)', dict(sleeve_type='Long, two-piece', neckline='Notched lapel collar', closure_type='Single button', pockets='Welt pockets'),
            [('jasika-b-flats.png','line drawing'),('jasika-back-flats.png','line drawing')])],
    finished={'A': j_fin, 'B': j_fin},
    reqs=[dict(role='Main fabric', structure='Woven', weight_cat_min='medium', weight_cat_max='heavy', stretch_required=False, extra_for_matching=True,
               notes='Smooth, tightly woven suitings like wool gabardine are hard to fuse with an iron and are not recommended.',
               recs=[('Wool melton','melton','Wool'),('Wool flannel','flannel','Wool'),('Crepe','crepe',None),('Tweed','tweed','Wool'),
                     ('Velvet','velvet',None),('Medium-heavy cotton',None,'Cotton'),('Medium-heavy linen',None,'Linen')]),
          dict(role='Lining', structure='Woven', weight_cat_min='light', weight_cat_max='light', stretch_required=False,
               recs=[('Rayon bemberg',None,'Cupro'),('Charmeuse','charmeuse',None),('Crepe de chine','crepe de chine','Silk')]),
          dict(role='Pocketing', structure='Woven', weight_cat_min='medium', weight_cat_max='medium',
               recs=[('Shirting','shirting','Cotton'),('Quilting cotton','quilting cotton','Cotton'),('Muslin','muslin','Cotton')]),
          dict(role='Weft interfacing', structure='Woven', weight_cat_min='medium', weight_cat_max='medium', notes='Used for the bulk of the jacket.',
               recs=[('Weft fusible interfacing','weft interfacing',None)]),
          dict(role='Knit interfacing', structure='Knit', weight_cat_min='light', weight_cat_max='light', notes='Top collar and lapel facing.',
               recs=[('Knit fusible interfacing','knit interfacing',None)]),
          dict(role='Horsehair canvas', structure='Woven', notes='Adds structure at the chest.',
               recs=[('Horsehair canvas','horsehair canvas',None)])],
    qty=jq,
))

# ---------------------------------------------------------------- June
SJ = ['0','2','4','6','8','10','12','14','16','18','20','22','24','26','28','30','32','34']
jw = [24,25,26,27,28,29,30,32,34,36,38,40,42,44,46,48,50,52]
jh = [33,34,35,36,37,38.5,40,42,44,46,48,50,52,54,56,58,60,62]
jun_fin = dict(waist=[31.5,32.5,33.5,34.5,35.5,37,38.5,40.5,42.5,44.5,46.5,48.5,50.5,52.5,54.5,56.5,58.5,60.5],
               hip=[35.8,36.8,37.8,38.8,39.8,40.3,41.8,43.8,45.8,47.8,49.8,51.8,53.8,55.8,57.8,59.8,61.8,63.8],
               front_rise=[9.8,10.1,10.4,10.8,11.1,11.4,11.8,12.1,12.4,12.8,13.1,13.5,13.8,14.1,14.5,14.9,15.3,15.6],
               back_rise=[14.4,14.4,15.1,15.4,15.8,16.1,16.5,16.9,17.3,17.6,18,18.4,18.8,19.1,19.5,19.9,20.1,20.5],
               thigh=[21.5,22.3,23,23.8,24.5,25.5,26.5,27.7,28.9,30.1,31.3,32.5,33.6,34.9,36,37.3,38.4,39.6])
P.append(dict(
    key='june', short='June', name='June Shorts & Pants', designer="Helen's Closet",
    category='Bottoms', difficulty='Advanced Beginner', garment_type='Elastic-waist shorts & pants', formats=[HOME, A0],
    raw='Light to medium weight woven fabrics with no stretch. Linen, cotton (lawn, poplin, voile, batiste, seersucker, shirting, chambray, quilting cotton, flannel), hemp, rayon/viscose challis or poplin, and Tencel. View A bias binding can be cut from 0.5 m/yd of contrast fabric.',
    sizes=[(s, None, None, w, h) for s, w, h in zip(SJ, jw, jh)],
    views=[('A','View A (petal shorts)', dict(pant_cut='Petal shorts', closure_type='Elastic waist with drawstring', pockets='None'), [('june-a-flats.png','line drawing')]),
           ('B','View B (shorts)', dict(pant_cut='Shorts', closure_type='Elastic waist with drawstring', pockets='Inseam pockets'), [('june-b-flats.png','line drawing')]),
           ('C','View C (wide-leg pants)', dict(pant_cut='Wide leg', closure_type='Elastic waist with drawstring', pockets='Inseam pockets'), [('june-c-flats.png','line drawing')])],
    finished={'A': dict(jun_fin, inseam=rep((3,18))), 'B': dict(jun_fin, inseam=rep((3,18))), 'C': dict(jun_fin, inseam=rep((26,18)))},
    reqs=[dict(role='Main fabric', structure='Woven', weight_cat_min='light', weight_cat_max='medium', stretch_required=False, non_stretch_required=True, extra_for_matching=True,
               notes='Extra fabric for napped/directional prints or lengthening more than 2".',
               recs=[('Linen',None,'Linen'),('Cotton lawn','lawn','Cotton'),('Cotton poplin','poplin','Cotton'),('Cotton voile','voile','Cotton'),
                     ('Batiste','batiste','Cotton'),('Seersucker','seersucker','Cotton'),('Chambray','chambray','Cotton'),('Quilting cotton','quilting cotton','Cotton'),
                     ('Cotton flannel','flannel','Cotton'),('Hemp',None,'Hemp'),('Rayon challis','challis','Rayon/viscose'),('Tencel',None,'Lyocell (Tencel)')]),
          dict(role='Contrast', structure='Woven', notes='Optional bias binding for View A.', recs=[]),
          dict(role='Interfacing', structure='Nonwoven', notes='2" x 3" scrap for drawstring buttonholes; no yardage listed.',
               recs=[('Fusible interfacing','fusible interfacing',None)])],
    qty=[('Main fabric','A',57,rep((1.1,5),(1.4,6),(1.6,2),(1.8,5)),rep((1,5),(1.3,6),(1.5,2),(1.6,5))),
         ('Main fabric','A',45,rep((1.3,5),(1.6,3),(1.9,3),(2.5,7)),rep((1.2,5),(1.5,3),(1.7,3),(2.3,7))),
         ('Main fabric','B',57,rep((1.3,8),(1.5,3),(1.8,7)),rep((1.2,8),(1.4,3),(1.6,7))),
         ('Main fabric','B',45,rep((1.3,8),(1.6,3),(2,7)),rep((1.2,8),(1.5,3),(1.8,7))),
         ('Main fabric','C',57,rep((2.5,8),(2.8,3),(3,7)),rep((2.3,8),(2.6,3),(2.7,7))),
         ('Main fabric','C',45,rep((2.5,5),(2.7,3),(3,3),(3.5,7)),rep((2.3,5),(2.5,3),(2.7,3),(3.2,7))),
         ('Contrast','A',None,rep((0.5,18)),rep((0.5,18)))],
))

# ---------------------------------------------------------------- Mave
SM = ['0','2','4','6','8','10','12','14','16','18']
m_fin = dict(waist=[37,38,39,40,41,42.5,44,45.5,47.5,49.5], hip=[42,43,44,45,46,47.5,49,50.5,52.5,54.5])
P.append(dict(
    key='mave', short='Mave', name='Mave Skirt', designer='True Bias',
    category='Bottoms', difficulty='Advanced Beginner', garment_type='Tiered elastic-waist skirt', formats=[HOME, A0, US36],
    raw='Main fabric: light to medium weight fabrics with drape that are 54" or wider, e.g. rayon challis, crepe, linen, cotton lawn, voile, silk, chiffon, and georgette. Lining (optional): light weight fabrics with drape, 54" or wider.',
    sizes=[(s, None, b, w, h) for s, b, w, h in zip(SM, [32,33,34,35,36,37.5,39,40.5,42.5,44.5],[26,27,28,29,30,31.5,33,34.5,36.5,38.5],[34,35,36,37,38,39.5,41,42.5,44.5,46.5])],
    views=[('MINI','Mini', dict(closure_type='Elastic waist with drawstring', pockets='Inseam pockets'), [('mave-mini-flats.png','line drawing')]),
           ('MIDI','Midi', dict(closure_type='Elastic waist with drawstring', pockets='Inseam pockets'), [('mave-midi-flats.png','line drawing')]),
           ('MAXI','Maxi', dict(closure_type='Elastic waist with drawstring', pockets='Inseam pockets'), [('mave-maxi-flats.png','line drawing')])],
    finished={'MINI': dict(m_fin, length=rep((20,10))), 'MIDI': dict(m_fin, length=rep((28.5,10))), 'MAXI': dict(m_fin, length=rep((37,10)))},
    reqs=[dict(role='Main fabric', structure='Woven', weight_cat_min='light', weight_cat_max='medium', stretch_required=False,
               notes='Fabric must be 54" or wider. Size chart "chest" stored as bust.',
               recs=[('Rayon challis','challis','Rayon/viscose'),('Crepe','crepe',None),('Linen',None,'Linen'),('Cotton lawn','lawn','Cotton'),
                     ('Voile','voile',None),('Silk',None,'Silk'),('Chiffon','chiffon',None),('Georgette','georgette',None)]),
          dict(role='Lining', structure='Woven', weight_cat_min='light', weight_cat_max='light', stretch_required=False, notes='Optional; 54" or wider.',
               recs=[('Rayon challis','challis','Rayon/viscose'),('Cotton lawn','lawn','Cotton'),('Voile','voile',None),('Chiffon','chiffon',None)])],
    qty=[('Main fabric','MINI',54,rep((1.6,10)),rep((1.5,10))), ('Main fabric','MIDI',54,rep((2,10)),rep((1.8,10))), ('Main fabric','MAXI',54,rep((2.5,10)),rep((2.3,10))),
         ('Lining','MINI',54,rep((1.4,10)),rep((1.3,10))), ('Lining','MIDI',54,rep((1.7,10)),rep((1.6,10))), ('Lining','MAXI',54,rep((2.2,10)),rep((2,10)))],
))

# ---------------------------------------------------------------- West End
SW = list('ABCDEFGHIJKLM')
bh = [40.125,41.75,43.75,45.625,47.625,49.625,51.625,53.875,56.25,58.625,61,63.375,65.75]
P.append(dict(
    key='westend', short='West End', name='West End Jacket', designer='Cami Made Patterns (Peppermint Magazine)',
    category='Outerwear', difficulty='Intermediate', garment_type='Unisex chore jacket', formats=[HOME, A0],
    raw='Medium to heavy weight woven fabrics such as denim, cotton twill, cotton canvas, corduroy. Fusible interfacing for the collar.',
    sizes=[(s, None, b, w, h) for s, b, w, h in zip(SW,
        [31.5,33,35,37,39,41,43,45.25,47.75,50,52.25,54.75,57],[25.25,26.75,28.75,30.75,32.75,34.75,36.5,39,41.25,43.75,46,48.5,50.75],
        [34.25,35.75,37.75,39.75,41.75,43.75,45.75,48,50.5,52.75,55,57.5,59.75])],
    views=[('A','View A', dict(sleeve_type='Long, dropped shoulder', neckline='Rounded collar', closure_type='Button front', pockets='Patch pockets'), [('westend-a-flats.png','line drawing')])],
    finished={'A': dict(bust=bh, hip=bh, length=rep((23.5,13)),
                        bicep=[15.125,15.5,16,16.625,17.25,17.875,19,19.625,20.375,21.125,22,22.75,23.5])},
    reqs=[dict(role='Main fabric', structure='Woven', weight_cat_min='medium', weight_cat_max='heavy', stretch_required=False,
               notes='Pattern lists one combined bust/hip finished measurement.',
               recs=[('Denim','denim','Cotton'),('Cotton twill','twill','Cotton'),('Cotton canvas','canvas','Cotton'),('Corduroy','corduroy',None)]),
          dict(role='Interfacing', structure='Nonwoven', notes='Collar only; no yardage listed.', recs=[('Fusible interfacing','fusible interfacing',None)])],
    qty=[('Main fabric','A',60,rep((1.875,5),(2.5,8)),rep((1.7,5),(2.3,8))), ('Main fabric','A',45,rep((3,5),(3.625,8)),rep((2.7,5),(3.3,8)))],
))

# ---------------------------------------------------------------- Wildwood (2 garments x 3 lengths = 6 views)
hh = [23.1,23.4,23.6,23.9,24.1,24.4,24.6,24.9,25.1,25.4,25.6,25.9,26.1,26.4,26.6,26.9,27.1,27.4]
lens = {'HIGH': ('High-hip', hh), 'LOW': ('Low-hip', [round(x+3.5,1) for x in hh]), 'MID': ('Mid-thigh', [round(x+9,1) for x in hh])}
ww_base = dict(bust=[36.3,37.3,38.3,39.3,40.3,41.8,43.3,45.3,47.3,49.3,51.3,53.3,55.3,57.3,59.3,61.3,63.3,65.3],
               hip=[37.6,38.2,39.6,40.4,41.6,42.8,44.4,46.4,48.4,50.4,52.4,54.4,56.4,58.4,60.4,62.4,64.4,66.4])
vest_sh = [3.2,3.3,3.4,3.4,3.5,3.6,3.7,3.9,4.1,4.3,4.5,4.7,4.9,5,5.2,5.4,5.6,5.8]
jack_sh = [3.7,3.8,3.9,3.9,4,4.1,4.2,4.4,4.6,4.8,5,5.1,5.4,5.5,5.7,5.9,6.1,6.2]
jack_bi = [14.8,15.4,16,16.5,17.1,17.8,18.4,19,19.8,20.5,21.1,21.9,22.6,23.3,24,24.8,25.4,26.1]
jack_sl = [24.3,24.4,24.5,24.6,24.8,24.9,25,25.1,25.3,25.4,25.5,25.6,25.9,26,26.1,26.3,26.4,26.5]
wviews, wfin = [], {}
for g, gname in [('VEST','View A vest'), ('JACKET','View B jacket')]:
    for lk, (lname, lvals) in lens.items():
        code = f'{g}-{lk}'
        slug = f"wildwood-{g.lower()}-{lname.lower()}-flats.png"
        attrs = dict(sleeve_type='Sleeveless' if g == 'VEST' else 'Long', neckline='Collarless round neck', closure_type='Snaps', pockets='Patch pockets')
        wviews.append((code, f'{gname}, {lname.lower()} length', attrs, [(slug,'line drawing'), ('wildwood-a-b-details.png','detail')]))
        f = dict(ww_base, length=lvals, shoulder=vest_sh if g == 'VEST' else jack_sh)
        if g == 'JACKET':
            f.update(bicep=jack_bi, sleeve_length=jack_sl)
        wfin[code] = f
def ranges(spec):  # spec: [(n_sizes, yd, m), ...] in size order
    y, m = [], []
    for n, a, b in spec:
        y += [a] * n; m += [b] * n
    return y, m
# size index groups: 0-6 = 4 sizes, 8-18 = 6, 20-34 = 8; 0-10 = 6, 12-34 = 12; 12-18 = 4
wq_spec = {
    ('VEST-HIGH',57): [(4,0.9,0.8),(6,1.4,1.3),(8,1.7,1.5)], ('VEST-LOW',57): [(4,1,0.9),(6,1.6,1.5),(8,2,1.8)], ('VEST-MID',57): [(4,1.3,1.2),(6,1.9,1.8),(8,2.2,2)],
    ('VEST-HIGH',45): [(18,1.8,1.6)], ('VEST-LOW',45): [(18,2,1.8)], ('VEST-MID',45): [(18,2.5,2.3)],
    ('JACKET-HIGH',57): [(6,1.6,1.4),(12,2.5,2.3)], ('JACKET-LOW',57): [(6,1.7,1.5),(12,2.7,2.5)], ('JACKET-MID',57): [(6,2,1.8),(12,3,2.8)],
    ('JACKET-HIGH',45): [(6,2.2,2),(4,2.5,2.3),(8,3.3,3)], ('JACKET-LOW',45): [(6,2.5,2.3),(4,2.7,2.5),(8,3.5,3.2)], ('JACKET-MID',45): [(6,2.8,2.6),(4,3,2.8),(8,3.8,3.5)],
}
wq = []
for (code, width), spec in wq_spec.items():
    y, m = ranges(spec)
    wq.append(('Outer fabric', code, width, y, m))
    wq.append(('Lining', code, width, y, m))
for code in wfin:
    wq.append(('Batting', code, 72, rep((2.5,18)), rep((2.29,18))))
ww_recs = [('Cotton',None,'Cotton'),('Flannel','flannel',None),('Linen',None,'Linen'),('Wool',None,'Wool'),('Hemp',None,'Hemp'),('Pre-quilted fabric','pre-quilted',None)]
P.append(dict(
    key='wildwood', short='Wildwood', name='Wildwood Jacket & Vest', designer="Helen's Closet",
    category='Outerwear', difficulty='Intermediate', garment_type='Quilted jacket & vest', formats=[HOME, A0],
    raw='Light to mid-weight fabrics with no stretch (3-6 oz) for both the outer fabric and the lining. Cotton, flannel, linen, wool, and hemp are all good choices. Use the batting of your choice for the middle layer. Pre-quilted fabric is also a great option. All sizes and views require a twin size batting (72" x 90").',
    sizes=[(s, None, b, w, h) for s, b, w, h in zip(SJ, [31,32,33,34,35,36.5,38,40,42,44,46,48,50,52,54,56,58,60], jw, jh)],
    views=wviews, finished=wfin,
    reqs=[dict(role='Outer fabric', structure='Woven', weight_cat_min='light', weight_cat_max='medium',
               weight_oz_min=3, weight_oz_max=6, weight_unit='oz/yd²', stretch_required=False, non_stretch_required=True,
               notes='Source table typos read as sizes 20-34 (vest high-hip 57" and jacket mid-thigh 45").', recs=ww_recs),
          dict(role='Lining', structure='Woven', weight_cat_min='light', weight_cat_max='medium',
               weight_oz_min=3, weight_oz_max=6, weight_unit='oz/yd²', stretch_required=False, non_stretch_required=True, notes='Same amount as the outer fabric.', recs=ww_recs),
          dict(role='Batting', structure='Nonwoven', notes='Twin size batting, 72" x 90". Cotton/poly batting is machine washable; silk or wool batting needs gentle washing.',
               recs=[('Cotton batting','batting','Cotton'),('Polyester batting','batting','Polyester'),('Wool batting','batting','Wool'),('Silk batting','batting','Silk')])],
    qty=wq,
))

# ---------------------------------------------------------------- view cleanup (step B)
# Sleeve type normalized to a fixed list for filtering; detail moves to description.
SLEEVE_MAP = {
    'Short, gathered into cuff': 'Short', 'Elbow, wide': 'Elbow', 'Long, cuffed': 'Long',
    'Three-quarter, shirred puff': 'Three-quarter', 'Long, cuffed, drop shoulder': 'Long',
    'Long, two-piece': 'Long', 'Long, dropped shoulder': 'Long', 'Sleeveless': 'Sleeveless', 'Long': 'Long'}

# Short statement of what each view is / how it differs from the pattern's other views.
VIEW_DESC = {
    ('reggie','A'): 'The only view: a wrap dress with gathered short sleeves finished with cuffs and a side tie.',
    ('quince','V1'): 'Long duster length with patch pockets and a waist tie.',
    ('quince','V2'): 'Shorter hip-length jacket; same front band, patch pockets and tie as the duster.',
    ('mileend','A'): 'Classic crewneck with neckband, cuffs and hem band.',
    ('mileend','B'): 'Crewneck with an added gathered band that can be cut from a contrast fabric.',
    ('mileend','C'): 'Hoodie with a crossover neckline and a kangaroo pocket.',
    ('belle','A'): 'The only view: button-front maxi dress with a shirred waist, shirred puff sleeves and side pockets.',
    ('genra','A'): 'Shirt length, with a deep V notched collar, dropped shoulders and cuffed long sleeves.',
    ('genra','B'): 'Shirtdress: the same collar and sleeves extended to dress length.',
    ('worship','A'): 'Straight-leg jeans with a zip fly and five pockets.',
    ('worship','B'): 'Flare-leg jeans; same fly and pockets, with a wider leg opening.',
    ('wrap','A'): 'The only view: a wrap skirt that closes with a waist tie.',
    ('jasika','A'): 'Flap welt pockets at the hip plus a chest welt pocket.',
    ('jasika','B'): 'Simpler welt pockets with no flaps.',
    ('june','A'): 'Petal shorts with curved, overlapping hems and bias-bound edges; no pockets.',
    ('june','B'): 'Classic elastic-waist shorts with inseam pockets.',
    ('june','C'): 'Full-length wide-leg pants with inseam pockets.',
    ('mave','MINI'): 'Shortest length (20" finished), tiered with inseam pockets.',
    ('mave','MIDI'): 'Mid-calf length (28.5" finished); the same tiers and pockets.',
    ('mave','MAXI'): 'Longest length (37" finished); the same tiers and pockets.',
    ('westend','A'): 'The only view: a unisex chore jacket with a rounded collar, button front and patch pockets.',
    ('wildwood','VEST-HIGH'): 'Quilted vest cropped at the high hip.',
    ('wildwood','VEST-LOW'): 'Quilted vest at low-hip length.',
    ('wildwood','VEST-MID'): 'Quilted vest at mid-thigh length, the longest vest.',
    ('wildwood','JACKET-HIGH'): 'Quilted jacket with long sleeves, cropped at the high hip.',
    ('wildwood','JACKET-LOW'): 'Quilted jacket with long sleeves at low-hip length.',
    ('wildwood','JACKET-MID'): 'Quilted jacket with long sleeves at mid-thigh length, the longest jacket.',
}
for _p in P:
    for _code, _label, _attrs, _ims in _p['views']:
        if _attrs.get('sleeve_type'):
            _attrs['sleeve_type'] = SLEEVE_MAP[_attrs['sleeve_type']]
        _attrs['description'] = VIEW_DESC[(_p['key'], _code)]
assert len(VIEW_DESC) == sum(len(_p['views']) for _p in P)

# Sample owner notes (clearly labeled samples). view_code None = applies to the whole pattern.
# images: storage paths for note photos; samples reuse the view drawings so nothing is broken.
NOTES = [
    ('june', 'C', 'Sample note: linen pants plan', 'Planning View C in a mid-weight linen, size 12. Check the 57" yardage before buying.', False,
        ['view-images/june-c-flats.png']),
    ('june', None, 'Sample note: elastic', 'Buy the waistband elastic before cutting so the casing width matches.', False, []),
    ('jasika', 'A', 'Sample note: muslin first', 'Make a muslin of the body to check shoulder fit before cutting wool.', True,
        ['view-images/jasika-a-flats.png', 'view-images/jasika-back-flats.png']),
    ('jasika', None, 'Sample note: interfacing order', 'Order weft interfacing and horsehair canvas together to save shipping.', True, []),
    ('worship', 'B', 'Sample note: denim weight', 'Look for 12 oz+ rigid denim for the flare view.', False, ['view-images/worship-b-flats.png']),
    ('wildwood', 'JACKET-LOW', 'Sample note: batting', 'Try cotton batting for washability; a twin size covers every view.', False,
        ['view-images/wildwood-jacket-low-hip-flats.png']),
    ('mave', 'MIDI', 'Sample note: fabric width', 'Needs 54" or wider fabric, so skip the 45" rayon in my stash.', False, ['view-images/mave-midi-flats.png']),
    ('mileend', 'C', 'Sample note: hoodie gift', 'Gift idea: View C in French terry.', True, ['view-images/mileend-c-flats.png']),
    ('reggie', None, 'Sample note: print placement', 'Buy extra fabric if using a large directional print.', False, ['view-images/reggie-a-flats.png']),
    ('belle', 'A', 'Sample note: shirring', 'Practice shirring with elastic thread on a scrap first.', False,
        ['view-images/belle-a-flats.png']),
    ('genra', 'B', 'Sample note: dress version', 'View B in a drapey viscose for summer.', False, ['view-images/genra-b-flats.png']),
    ('westend', None, 'Sample note: topstitching', 'Use topstitching thread and a denim needle.', True, ['view-images/westend-a-flats.png']),
]
