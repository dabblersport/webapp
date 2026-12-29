// KAN-1118: where the frames of `Classes & Courses.dc.html` put their words:
// frame -> (text, left, baseline), measured from the rendered design.
const Map<String, List<(String, double, double)>> frameExpected =
    <String, List<(String, double, double)>>{
      '2A_EN': <(String, double, double)>[
        ('Junior Football Skills', 18.0, 170.0),
        ('Hosted by', 63.0, 201.0),
        ('Session 3 of 8', 63.0, 282.0),
        ('Mon 5 Jan · 6:00 PM', 67.0, 357.5),
        ('Al Quoz Pitch 3', 33.0, 528.0),
        ('AED 60', 33.0, 609.5),
      ],
      '2F_EN': <(String, double, double)>[
        ('This class was cancelled', 62.0, 281.0),
        ('Find another class', 147.14, 799.7),
      ],
      '3A_EN': <(String, double, double)>[
        ('Junior Football Skills', 18.0, 170.0),
        ('Pay at venue', 121.25, 270.5),
        ('Schedule', 59.0, 319.0),
        ('AED 400', 31.0, 454.0),
        ('Sessions', 33.0, 532.0),
      ],
      '5A_EN': <(String, double, double)>[
        ('Manage class', 141.42, 82.5),
        ('10/12', 31.0, 203.0),
        ('Roster', 33.0, 294.0),
        ('Sara M.', 79.0, 339.5),
        ('Edit', 94.5, 770.7),
        ('Cancel class', 164.0, 813.0),
      ],
      '5A_AR': <(String, double, double)>[
        ('إدارة الحصة', 180.77, 80.5),
        ('تعديل', 270.83, 765.7),
        ('إلغاء الحصة', 165.63, 811.0),
      ],
      '5C_EN': <(String, double, double)>[
        ('Manage course', 136.28, 94.5),
        ('12 enrolled · 4 left', 121.25, 177.0),
        ('Sessions roster', 18.0, 209.0),
        ('3 · 12 Jan', 170.36, 239.0),
        ('Noor T.', 79.0, 550.0),
      ],
      '5B_EN': <(String, double, double)>[
        ('Cancel this class?', 18.0, 551.0),
        ('Reason (shared with players)', 18.0, 637.0),
        ('Keep class', 167.73, 799.7),
      ],
      '5D_EN': <(String, double, double)>[
        ('New booking', 85.0, 155.0),
        ('2 min', 336.17, 154.0),
        ('Class is full', 85.0, 233.0),
        ('Yesterday', 318.67, 388.0),
      ],
      '7A_EN': <(String, double, double)>[
        ('Mon 5 Jan · 6:00 PM', 52.0, 741.0),
        ('Add to calendar', 61.83, 799.7),
      ],
      '7B_EN': <(String, double, double)>[
        ('02', 34.84, 435.0),
        ('A booked player leaves', 69.0, 645.0),
        ('Got it', 272.53, 799.7),
      ],
      '7C_EN': <(String, double, double)>[
        ('Leave this class?', 18.0, 718.0),
        ('Stay', 92.95, 799.7),
      ],
      '7E_EN': <(String, double, double)>[
        ('This class was cancelled', 18.0, 664.0),
        ('Find another class', 147.14, 799.7),
      ],
    };
