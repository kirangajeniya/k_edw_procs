
CREATE VIEW premium_singapore.wica_claim_injuries

AS
WITH All_injuries AS (SELECT *,ROW_NUMBER() OVER (PARTITION BY c.claim ORDER BY c.entdat DESC, c.enttim DESC,sno	) AS rn
				       FROM	AW_SRC.premium_singapore.ihm043 c
					)
SELECT i1.claim,
       i1.entdat,
       i1.enttim,
       i1.usrid,
       i1.sno,
       i1.tyinj,
       i1.tyinjoth,
       i1.injbprts,
       i2.entdat AS entdat_2,
       i2.enttim AS enttim_2,
       i2.usrid AS usrid_2,
       i2.sno AS sno_2,
       i2.tyinj AS tyinj_2,
       i2.tyinjoth AS tyinjoth_2,
       i2.injbprts AS injbprts_2,
       i3.entdat AS entdat_3,
       i3.enttim AS enttim_3,
       i3.usrid AS usrid_3,
       i3.sno AS sno_3,
       i3.tyinj AS tyinj_3,
       i3.tyinjoth AS tyinjoth_3,
       i3.injbprts AS injbprts_3,
       i4.entdat AS entdat_4,
       i4.enttim AS enttim_4,
       i4.usrid AS usrid_4,
       i4.sno AS sno_4,
       i4.tyinj AS tyinj_4,
       i4.tyinjoth AS tyinjoth_4,
       i4.injbprts AS injbprts_4,
       i5.entdat AS entdat_5,
       i5.enttim AS enttim_5,
       i5.usrid AS usrid_5,
       i5.sno AS sno_5,
       i5.tyinj AS tyinj_5,
       i5.tyinjoth AS tyinjoth_5,
       i5.injbprts AS injbprts_5,
       i6.entdat AS entdat_6,
       i6.enttim AS enttim_6,
       i6.usrid AS usrid_6,
       i6.sno AS sno_6,
       i6.tyinj AS tyinj_6,
       i6.tyinjoth AS tyinjoth_6,
       i6.injbprts AS injbprts_6,
       i7.entdat AS entdat_7,
       i7.enttim AS enttim_7,
       i7.usrid AS usrid_7,
       i7.sno AS sno_7,
       i7.tyinj AS tyinj_7,
       i7.tyinjoth AS tyinjoth_7,
       i7.injbprts AS injbprts_7
FROM All_injuries i1
    LEFT JOIN All_injuries i2
        ON i1.claim = i2.claim
           AND i2.rn = 2
    LEFT JOIN All_injuries i3
        ON i1.claim = i3.claim
           AND i3.rn = 3
    LEFT JOIN All_injuries i4
        ON i1.claim = i4.claim
           AND i4.rn = 4
    LEFT JOIN All_injuries i5
        ON i1.claim = i5.claim
           AND i5.rn = 5
    LEFT JOIN All_injuries i6
        ON i1.claim = i6.claim
           AND i6.rn = 6
    LEFT JOIN All_injuries i7
        ON i1.claim = i7.claim
           AND i7.rn = 7
WHERE i1.rn = 1;

