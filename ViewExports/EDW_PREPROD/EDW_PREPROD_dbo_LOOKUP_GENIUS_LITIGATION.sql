




CREATE VIEW [dbo].[LOOKUP_GENIUS_LITIGATION]
AS                                                                                                                                                                                                                           
SELECT        *
FROM            (SELECT        CAST(zkfa.FAFANO AS varchar) COLLATE DATABASE_DEFAULT AS ClaimCode, zkfa.FAFAMR COLLATE DATABASE_DEFAULT AS ClaimNumber, 
                                                    SUBSTRING(znnr.NRNRNR, 1, 3) COLLATE DATABASE_DEFAULT AS LitSecCode, CASE substring(znnr.NRNRNR, 1, 3) 
                                                    WHEN 'UDL' THEN 'UNDERLYING CLAIM:' ELSE 'COVERAGE DISPUTE:' END COLLATE DATABASE_DEFAULT AS LitSecDesc, 
                                                    zhcv.CVV235 COLLATE DATABASE_DEFAULT AS FieldDesc, COALESCE (ISNULL(SUBSTRING(znnr.NRNRNR, 12, 63), ''), '') COLLATE DATABASE_DEFAULT
                                                     AS FieldValue
                          FROM            SRC_GENIUS_DB.dbo.ZUNIDF00_NameInvolvement zuni INNER JOIN
                                                    SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine znnr ON zuni.NINRGU = znnr.NRNRGU INNER JOIN
                                                    SRC_GENIUS_DB.dbo.ZHCVDF00 zhcv ON CVVG01 = 'LI' AND CVV243 = substring(znnr.NRNRNR, 5, 4) INNER JOIN
                                                    SRC_GENIUS_DB.dbo.ZKFADF00_ClaimMaster zkfa ON zuni.NIFANO = zkfa.FAFANO AND zuni.NINUCD = 'CLM') AS SourceTable PIVOT (MAX(FieldValue) 
                         FOR FieldDesc IN ([Arbitration                   ], [Assigned Mediator             ], [AW Arbitrator                 ], [AW Coverage Attorneys(s)      ], [AW Coverage Firm(s)           ], 
                         [Chairman                      ], [Country                       ], [Defense Counsel Attorney(s)   ], [Defense Firm(s)               ], [Gross Verdict                 ], 
                         [Ground Up Settlement          ], [Insured Coverage Attorney(s)  ], [Insured Coverage Firm(s)      ], [Judge                         ], [Jurisdiction                  ], 
                         [Lead Plaintiff Attorney Firms ], [Litigation                    ], [Litigation/Arbitration Result ], [Mediation                     ], [Plaintiff Arbitrator          ], [Plaintiff Attorney(s)         ], 
                         [State                         ], [Venue                         ], [Venue Type                    ])) AS PivotTable;



