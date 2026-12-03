
CREATE VIEW [dbo].LOOKUP_BrokerScheme
AS
    SELECT  MAPORF COLLATE Latin1_General_CI_AI PolicyNumber ,
            NCLHNM COLLATE Latin1_General_CI_AI Broker ,
            SUBSTRING(NRNRNR,14,LEN(nrnrnr)-13) BrokerScheme
    FROM    SRC_GENIUS_DB.dbo.ZUNIDF00_NameInvolvement
            INNER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine ON NINRGU = NRNRGU
            INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master ON MAMANU = NIMANU
                                                            AND NIMASE = MAMASE
                                                            AND NINITP = '4'
            INNER JOIN SRC_GENIUS_DB.dbo.ZNNCDF00_CompanyDetail ON NINACD = NCNACD
                                                              AND NCNQSQ = '001';


