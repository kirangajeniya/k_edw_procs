-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_GENIUS_ISSUANCE


CREATE PROCEDURE dbo.usp_load_LOOKUP_GENIUS_ISSUANCE
AS

 /*****************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_GENIUS_ISSUANCE
	**		Desc:	This proc loads data into
	**          EDW_PREPROD.dbo.LOOKUP_GENIUS_ISSUANCE.
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		03/06/2019	Tom Pickrell       Initial version.
	**
	******************************************************************************/
	
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED
	
    SET NOCOUNT ON
   -- SET ANSI_WARNINGS OFF 
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vdt_data_datetime DATETIME ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50)

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION

        TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_POLICY_ISSUANCE;
        INSERT  INTO EDW_PREPROD.dbo.LOOKUP_POLICY_ISSUANCE
 -- CASG, CASP and PROP
                SELECT     DISTINCT
                        LTRIM(RTRIM(zuma.MAPORF)) COLLATE Latin1_General_CI_AI AS PolicyNumber ,
                        LTRIM(RTRIM(zuma.MAMANU)) + LTRIM(RTRIM(zuma.MAMASE)) AS PolicyCode ,
                        LTRIM(RTRIM(zuma.MAMANU)) + LTRIM(RTRIM(zuma.MAMASE))
                        + LTRIM(RTRIM(zuco.CORKRS)) + LTRIM(RTRIM(zuco.COSDSQ)) COLLATE Latin1_General_CI_AI AS SDCode ,
                        CONVERT(INTEGER, NULL) NbrTimesPolicyHasBeenReturnedbyBroker ,
                        CONVERT(DATETIME, NULL) DateFinalRevisedPolicySenttoBroker ,
                        CONVERT(VARCHAR(5), NULL) ManuscriptEndorsements ,
                        CONVERT(VARCHAR(5), NULL) ManuscriptEndorsementsAuthorized ,
                        CONVERT(VARCHAR(5), NULL) FFIssuanceEndorsementUsed ,
                        CONVERT(VARCHAR(5), NULL) PolicyReturnedforCorrections ,
                        CONVERT(VARCHAR(50), NULL) IssuanceComments ,
                        CONVERT(VARCHAR(100), NULL) IssuanceReasons
                FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section zusk ON MAMANU = SKMANU
                                                              AND MAMASE = SKMASE
                                                              AND SKRECD IN (
                                                              'LIA', 'F05' )
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail zusf ON SKMANU = SFMANU
                                                              AND SKMASE = SFMASE
                                                              AND SKRKRS = SFRKRS
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco ON SFMANU = zuco.COMANU
                                                              AND SFMASE = zuco.COMASE
                                                              AND SFRKRS = CORKRS
                                                              AND SFSDSQ = COSDSQ
                                                              AND zuco.COCTCO = 'OCC'
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 zum0 ON zuco.COMANU = zum0.M0MANU
                                                              AND zuco.COMASE = zum0.M0MASE
                                                              AND zuco.COCVSQ = zum0.M0CVSQ
                                                              AND zuco.CORKRS = zum0.M0RKRS
                                                              AND zuco.COSDSQ = zum0.M0SDSQ
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 zumy ON zum0.M0EDSG = zumy.MYEDSG
                        INNER JOIN SRC_GENIUS_DB.dbo.ZHNGDF00_NarrativeGroup zhng ON COCVNG = zhng.NGNRGU
                        INNER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine znnr ON NRNRGU = NGNRGU
                WHERE   1 = 1
                        AND ( ( zuma.MAMAPC LIKE '%casg%' )
                              OR ( zuma.MAMAPC LIKE '%casp%' )
                              OR ( zuma.MAMAPC LIKE '%prop%' )
                            )
                        AND zuco.COSDSQ = '001' -- ignore subsequent section details
                UNION ALL
				-- CASH
                SELECT     DISTINCT
                        LTRIM(RTRIM(zuma.MAPORF)) COLLATE Latin1_General_CI_AI AS PolicyNumber ,
                        LTRIM(RTRIM(zuma.MAMANU)) + LTRIM(RTRIM(zuma.MAMASE)) AS PolicyCode ,
                        LTRIM(RTRIM(zuma.MAMANU)) + LTRIM(RTRIM(zuma.MAMASE))
                        + LTRIM(RTRIM(zuco.CORKRS)) + LTRIM(RTRIM(zuco.COSDSQ)) COLLATE Latin1_General_CI_AI AS SDCode ,
                        CONVERT(INTEGER, NULL) NbrTimesPolicyHasBeenReturnedbyBroker ,
                        CONVERT(DATETIME, NULL) DateFinalRevisedPolicySenttoBroker ,
                        CONVERT(VARCHAR(5), NULL) ManuscriptEndorsements ,
                        CONVERT(VARCHAR(5), NULL) ManuscriptEndorsementsAuthorized ,
                        CONVERT(VARCHAR(5), NULL) FFIssuanceEndorsementUsed ,
                        CONVERT(VARCHAR(5), NULL) PolicyReturnedforCorrections ,
                        CONVERT(VARCHAR(50), NULL) IssuanceComments ,
                        CONVERT(VARCHAR(100), NULL) IssuanceReasons
                FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section zusk ON MAMANU = SKMANU
                                                              AND MAMASE = SKMASE
                                                              AND SKRECD = 'LIA'
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail zusf ON SKMANU = SFMANU
                                                              AND SKMASE = SFMASE
                                                              AND SKRKRS = SFRKRS
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco ON SFMANU = zuco.COMANU
                                                              AND SFMASE = zuco.COMASE
                                                              AND SFRKRS = CORKRS
                                                              AND SFSDSQ = COSDSQ
                                                              AND zuco.COCTCO = 'DATA'
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 zum0 ON zuco.COMANU = zum0.M0MANU
                                                              AND zuco.COMASE = zum0.M0MASE
                                                              AND zuco.COCVSQ = zum0.M0CVSQ
                                                              AND zuco.CORKRS = zum0.M0RKRS
                                                              AND zuco.COSDSQ = zum0.M0SDSQ
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 zumy ON zum0.M0EDSG = zumy.MYEDSG
                        INNER JOIN SRC_GENIUS_DB.dbo.ZHNGDF00_NarrativeGroup zhng ON COCVNG = zhng.NGNRGU
                        INNER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine znnr ON NRNRGU = NGNRGU
                WHERE   1 = 1
                        AND ( ( zuma.MAMAPC LIKE '%cash%' ) )
                        AND zuco.COSDSQ = '001' -- ignore subsequent section details
                ORDER BY 1;
			
			-- 01 NbrTimesPolicyHasBeenReturnedbyBroker
        UPDATE  lkp
        SET     NbrTimesPolicyHasBeenReturnedbyBroker = CONVERT(INTEGER, SUBSTRING(nrnrnr,
                                                              7,
                                                              LEN(nrnrnr) - 6))
        FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
                INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section zusk ON SKMANU = MAMANU
                                                              AND SKMASE = MAMASE
                INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco ON zuma.MAMANU = zuco.COMANU
                                                              AND zuma.MAMASE = zuco.COMASE
                INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 zum0 ON zuco.COMANU = zum0.M0MANU
                                                              AND zuco.COMASE = zum0.M0MASE
                                                              AND zuco.COCVSQ = zum0.M0CVSQ
                INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 zumy ON zum0.M0EDSG = zumy.MYEDSG
                INNER JOIN SRC_GENIUS_DB.dbo.ZHNGDF00_NarrativeGroup zhng ON COCVNG = zhng.NGNRGU
                INNER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine znnr ON NRNRGU = NGNRGU
                INNER JOIN EDW_PREPROD.dbo.LOOKUP_POLICY_ISSUANCE lkp ON lkp.SDCode = LTRIM(RTRIM(zuma.MAMANU))
                                                              + LTRIM(RTRIM(zuma.MAMASE))
                                                              + LTRIM(RTRIM(zuco.CORKRS))
                                                              + LTRIM(RTRIM(zuco.COSDSQ)) COLLATE Latin1_General_CI_AI
        WHERE   1 = 1
                AND ( ( zuma.MAMAPC LIKE '%casg%' )
                      OR ( zuma.MAMAPC LIKE '%casp%' )
                    )
                AND SKRECD = 'LIA'
                AND ( zuco.COCTCO = 'OCC' )
                AND LEFT(NRNRNR, 5) = 'PIS01';
		
		-- 01 PROP
		UPDATE  lkp
        SET     NbrTimesPolicyHasBeenReturnedbyBroker = CONVERT(INTEGER, SUBSTRING(nrnrnr,
                                                              7,
                                                              LEN(nrnrnr) - 6))
        FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
                INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section zusk ON SKMANU = MAMANU
                                                              AND SKMASE = MAMASE
                INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco ON zuma.MAMANU = zuco.COMANU
                                                              AND zuma.MAMASE = zuco.COMASE
                INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 zum0 ON zuco.COMANU = zum0.M0MANU
                                                              AND zuco.COMASE = zum0.M0MASE
                                                              AND zuco.COCVSQ = zum0.M0CVSQ
                INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 zumy ON zum0.M0EDSG = zumy.MYEDSG
                INNER JOIN SRC_GENIUS_DB.dbo.ZHNGDF00_NarrativeGroup zhng ON COCVNG = zhng.NGNRGU
                INNER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine znnr ON NRNRGU = NGNRGU
                INNER JOIN EDW_PREPROD.dbo.LOOKUP_POLICY_ISSUANCE lkp ON lkp.SDCode = LTRIM(RTRIM(zuma.MAMANU))
                                                              + LTRIM(RTRIM(zuma.MAMASE))
                                                              + LTRIM(RTRIM(zuco.CORKRS))
                                                              + LTRIM(RTRIM(zuco.COSDSQ)) COLLATE Latin1_General_CI_AI
        WHERE   1 = 1
                AND zuma.MAMAPC LIKE '%prop%' 
                AND SKRECD = 'F05'
                AND ( zuco.COCTCO = 'OCC' )
                AND LEFT(NRNRNR, 5) = 'PIS01';
		
		-- 01 CASH
        UPDATE  lkp
        SET     NbrTimesPolicyHasBeenReturnedbyBroker = CONVERT(INTEGER, CASE
                                                              WHEN SUBSTRING(nrnrnr,
                                                              7,
                                                              LEN(nrnrnr) - 6) IN (
                                                              'None', 'No' )
                                                              THEN 0
                                                              ELSE SUBSTRING(nrnrnr,
                                                              7,
                                                              LEN(nrnrnr) - 6)
                                                              END)
        FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
                INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section zusk ON SKMANU = MAMANU
                                                              AND SKMASE = MAMASE
                INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco ON zuma.MAMANU = zuco.COMANU
                                                              AND zuma.MAMASE = zuco.COMASE
                INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 zum0 ON zuco.COMANU = zum0.M0MANU
                                                              AND zuco.COMASE = zum0.M0MASE
                                                              AND zuco.COCVSQ = zum0.M0CVSQ
                INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 zumy ON zum0.M0EDSG = zumy.MYEDSG
                INNER JOIN SRC_GENIUS_DB.dbo.ZHNGDF00_NarrativeGroup zhng ON COCVNG = zhng.NGNRGU
                INNER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine znnr ON NRNRGU = NGNRGU
                INNER JOIN EDW_PREPROD.dbo.LOOKUP_POLICY_ISSUANCE lkp ON lkp.SDCode = LTRIM(RTRIM(zuma.MAMANU))
                                                              + LTRIM(RTRIM(zuma.MAMASE))
                                                              + LTRIM(RTRIM(zuco.CORKRS))
                                                              + LTRIM(RTRIM(zuco.COSDSQ)) COLLATE Latin1_General_CI_AI
        WHERE   1 = 1
                AND ( ( zuma.MAMAPC LIKE '%cash%' ) )
                AND SKRECD = 'LIA'
                AND ( zuco.COCTCO = 'DATA' )
                AND LEFT(NRNRNR, 5) = 'PIS01';
				
		-- 02 DateFinalRevisedPolicySenttoBroker
				
        UPDATE  lkp
        SET     DateFinalRevisedPolicySenttoBroker = EDW_Staging.dbo.udfOconv(CONVERT(VARCHAR, SUBSTRING(nrnrnr,
                                                              7,
                                                              LEN(nrnrnr) - 6), 1))
        FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
                INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section zusk ON SKMANU = MAMANU
                                                              AND SKMASE = MAMASE
                INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco ON zuma.MAMANU = zuco.COMANU
                                                              AND zuma.MAMASE = zuco.COMASE
                INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 zum0 ON zuco.COMANU = zum0.M0MANU
                                                              AND zuco.COMASE = zum0.M0MASE
                                                              AND zuco.COCVSQ = zum0.M0CVSQ
                INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 zumy ON zum0.M0EDSG = zumy.MYEDSG
                INNER JOIN SRC_GENIUS_DB.dbo.ZHNGDF00_NarrativeGroup zhng ON COCVNG = zhng.NGNRGU
                INNER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine znnr ON NRNRGU = NGNRGU
                INNER JOIN EDW_PREPROD.dbo.LOOKUP_POLICY_ISSUANCE lkp ON lkp.SDCode = LTRIM(RTRIM(zuma.MAMANU))
                                                              + LTRIM(RTRIM(zuma.MAMASE))
                                                              + LTRIM(RTRIM(zuco.CORKRS))
                                                              + LTRIM(RTRIM(zuco.COSDSQ)) COLLATE Latin1_General_CI_AI
        WHERE   1 = 1
                AND ( ( zuma.MAMAPC LIKE '%casg%' )
                      OR ( zuma.MAMAPC LIKE '%casp%' )
                      
                    )
                AND ( SKRECD = 'LIA'
                      OR SKRECD = 'F05'
                    )
                AND ( zuco.COCTCO = 'OCC' )
                AND LEFT(NRNRNR, 5) = 'PIS02'
                AND ISNULL(CONVERT(VARCHAR, SUBSTRING(NRNRNR, 7,
                                                      LEN(NRNRNR) - 6), 1), 0) <> '0';
		-- 02 Prop
		      UPDATE  lkp
        SET     DateFinalRevisedPolicySenttoBroker = EDW_Staging.dbo.udfOconv(CONVERT(VARCHAR, SUBSTRING(nrnrnr,
                                                              7,
                                                              LEN(nrnrnr) - 6), 1))
        FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
                INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section zusk ON SKMANU = MAMANU
                                                              AND SKMASE = MAMASE
                INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco ON zuma.MAMANU = zuco.COMANU
                                                              AND zuma.MAMASE = zuco.COMASE
                INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 zum0 ON zuco.COMANU = zum0.M0MANU
                                                              AND zuco.COMASE = zum0.M0MASE
                                                              AND zuco.COCVSQ = zum0.M0CVSQ
                INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 zumy ON zum0.M0EDSG = zumy.MYEDSG
                INNER JOIN SRC_GENIUS_DB.dbo.ZHNGDF00_NarrativeGroup zhng ON COCVNG = zhng.NGNRGU
                INNER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine znnr ON NRNRGU = NGNRGU
                INNER JOIN EDW_PREPROD.dbo.LOOKUP_POLICY_ISSUANCE lkp ON lkp.SDCode = LTRIM(RTRIM(zuma.MAMANU))
                                                              + LTRIM(RTRIM(zuma.MAMASE))
                                                              + LTRIM(RTRIM(zuco.CORKRS))
                                                              + LTRIM(RTRIM(zuco.COSDSQ)) COLLATE Latin1_General_CI_AI
        WHERE   1 = 1
                AND zuma.MAMAPC LIKE '%prop%' 
                AND SKRECD = 'F05'
                AND ( zuco.COCTCO = 'OCC' )
                AND LEFT(NRNRNR, 5) = 'PIS02'
                AND ISNULL(CONVERT(VARCHAR, SUBSTRING(NRNRNR, 7,
                                                      LEN(NRNRNR) - 6), 1), 0) <> '0';
		-- 02 cash
        UPDATE  lkp
        SET     DateFinalRevisedPolicySenttoBroker = EDW_Staging.dbo.udfOconv(CONVERT(VARCHAR, SUBSTRING(nrnrnr,
                                                              7,
                                                              LEN(nrnrnr) - 6), 1))
        FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
                INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section zusk ON SKMANU = MAMANU
                                                              AND SKMASE = MAMASE
                INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco ON zuma.MAMANU = zuco.COMANU
                                                              AND zuma.MAMASE = zuco.COMASE
                INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 zum0 ON zuco.COMANU = zum0.M0MANU
                                                              AND zuco.COMASE = zum0.M0MASE
                                                              AND zuco.COCVSQ = zum0.M0CVSQ
                INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 zumy ON zum0.M0EDSG = zumy.MYEDSG
                INNER JOIN SRC_GENIUS_DB.dbo.ZHNGDF00_NarrativeGroup zhng ON COCVNG = zhng.NGNRGU
                INNER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine znnr ON NRNRGU = NGNRGU
                INNER JOIN EDW_PREPROD.dbo.LOOKUP_POLICY_ISSUANCE lkp ON lkp.SDCode = LTRIM(RTRIM(zuma.MAMANU))
                                                              + LTRIM(RTRIM(zuma.MAMASE))
                                                              + LTRIM(RTRIM(zuco.CORKRS))
                                                              + LTRIM(RTRIM(zuco.COSDSQ)) COLLATE Latin1_General_CI_AI
        WHERE   1 = 1
                AND ( ( zuma.MAMAPC LIKE '%cash%' ) )
                AND SKRECD = 'LIA'
                AND ( zuco.COCTCO = 'DATA' )
                AND LEFT(NRNRNR, 5) = 'PIS02'
                AND ISNULL(CONVERT(VARCHAR, SUBSTRING(NRNRNR, 7,
                                                      LEN(NRNRNR) - 6), 1), 0) <> '0';
		-- 03 ManuscriptEndorsements
        UPDATE  lkp
        SET     ManuscriptEndorsements = CONVERT(VARCHAR(5), REPLACE(REPLACE(SUBSTRING(nrnrnr,
                                                              7,
                                                              LEN(nrnrnr) - 6),
                                                              'Y', 'Yes'), 'N',
                                                              'No'))
        FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
                INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section zusk ON SKMANU = MAMANU
                                                              AND SKMASE = MAMASE
                INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco ON zuma.MAMANU = zuco.COMANU
                                                              AND zuma.MAMASE = zuco.COMASE
                INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 zum0 ON zuco.COMANU = zum0.M0MANU
                                                              AND zuco.COMASE = zum0.M0MASE
                                                              AND zuco.COCVSQ = zum0.M0CVSQ
                INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 zumy ON zum0.M0EDSG = zumy.MYEDSG
                INNER JOIN SRC_GENIUS_DB.dbo.ZHNGDF00_NarrativeGroup zhng ON COCVNG = zhng.NGNRGU
                INNER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine znnr ON NRNRGU = NGNRGU
                INNER JOIN EDW_PREPROD.dbo.LOOKUP_POLICY_ISSUANCE lkp ON lkp.SDCode = LTRIM(RTRIM(zuma.MAMANU))
                                                              + LTRIM(RTRIM(zuma.MAMASE))
                                                              + LTRIM(RTRIM(zuco.CORKRS))
                                                              + LTRIM(RTRIM(zuco.COSDSQ)) COLLATE Latin1_General_CI_AI
        WHERE   1 = 1
                AND ( ( zuma.MAMAPC LIKE '%casg%' )
                      OR ( zuma.MAMAPC LIKE '%casp%' )
                    )
                AND SKRECD = 'LIA'
                AND ( zuco.COCTCO = 'OCC' )
                AND LEFT(NRNRNR, 5) = 'PIS03';
		-- 03 PROP
		UPDATE  lkp
        SET     ManuscriptEndorsements = CONVERT(VARCHAR(5), REPLACE(REPLACE(SUBSTRING(nrnrnr,
                                                              7,
                                                              LEN(nrnrnr) - 6),
                                                              'Y', 'Yes'), 'N',
                                                              'No'))
        FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
                INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section zusk ON SKMANU = MAMANU
                                                              AND SKMASE = MAMASE
                INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco ON zuma.MAMANU = zuco.COMANU
                                                              AND zuma.MAMASE = zuco.COMASE
                INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 zum0 ON zuco.COMANU = zum0.M0MANU
                                                              AND zuco.COMASE = zum0.M0MASE
                                                              AND zuco.COCVSQ = zum0.M0CVSQ
                INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 zumy ON zum0.M0EDSG = zumy.MYEDSG
                INNER JOIN SRC_GENIUS_DB.dbo.ZHNGDF00_NarrativeGroup zhng ON COCVNG = zhng.NGNRGU
                INNER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine znnr ON NRNRGU = NGNRGU
                INNER JOIN EDW_PREPROD.dbo.LOOKUP_POLICY_ISSUANCE lkp ON lkp.SDCode = LTRIM(RTRIM(zuma.MAMANU))
                                                              + LTRIM(RTRIM(zuma.MAMASE))
                                                              + LTRIM(RTRIM(zuco.CORKRS))
                                                              + LTRIM(RTRIM(zuco.COSDSQ)) COLLATE Latin1_General_CI_AI
        WHERE   1 = 1
                AND zuma.MAMAPC LIKE '%prop%' 
                AND SKRECD = 'F05'
                AND ( zuco.COCTCO = 'OCC' )
                AND LEFT(NRNRNR, 5) = 'PIS03';
		-- 03 cash
        UPDATE  lkp
        SET     ManuscriptEndorsements = CONVERT(VARCHAR(5), REPLACE(REPLACE(SUBSTRING(nrnrnr,
                                                              7,
                                                              LEN(nrnrnr) - 6),
                                                              'Y', 'Yes'), 'N',
                                                              'No'))
        FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
                INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section zusk ON SKMANU = MAMANU
                                                              AND SKMASE = MAMASE
                INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco ON zuma.MAMANU = zuco.COMANU
                                                              AND zuma.MAMASE = zuco.COMASE
                INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 zum0 ON zuco.COMANU = zum0.M0MANU
                                                              AND zuco.COMASE = zum0.M0MASE
                                                              AND zuco.COCVSQ = zum0.M0CVSQ
                INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 zumy ON zum0.M0EDSG = zumy.MYEDSG
                INNER JOIN SRC_GENIUS_DB.dbo.ZHNGDF00_NarrativeGroup zhng ON COCVNG = zhng.NGNRGU
                INNER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine znnr ON NRNRGU = NGNRGU
                INNER JOIN EDW_PREPROD.dbo.LOOKUP_POLICY_ISSUANCE lkp ON lkp.SDCode = LTRIM(RTRIM(zuma.MAMANU))
                                                              + LTRIM(RTRIM(zuma.MAMASE))
                                                              + LTRIM(RTRIM(zuco.CORKRS))
                                                              + LTRIM(RTRIM(zuco.COSDSQ)) COLLATE Latin1_General_CI_AI
        WHERE   1 = 1
                AND ( ( zuma.MAMAPC LIKE '%cash%' ) )
                AND SKRECD = 'LIA'
                AND ( zuco.COCTCO = 'DATA' )
                AND LEFT(NRNRNR, 5) = 'PIS03';
		
		-- 04 ManuscriptEndorsementsAuthorized
        UPDATE  lkp
        SET     ManuscriptEndorsementsAuthorized = CONVERT(VARCHAR(5), REPLACE(REPLACE(SUBSTRING(nrnrnr,
                                                              7,
                                                              LEN(nrnrnr) - 6),
                                                              'Y', 'Yes'), 'N',
                                                              'No'))
        FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
                INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section zusk ON SKMANU = MAMANU
                                                              AND SKMASE = MAMASE
                INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco ON zuma.MAMANU = zuco.COMANU
                                                              AND zuma.MAMASE = zuco.COMASE
                INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 zum0 ON zuco.COMANU = zum0.M0MANU
                                                              AND zuco.COMASE = zum0.M0MASE
                                                              AND zuco.COCVSQ = zum0.M0CVSQ
                INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 zumy ON zum0.M0EDSG = zumy.MYEDSG
                INNER JOIN SRC_GENIUS_DB.dbo.ZHNGDF00_NarrativeGroup zhng ON COCVNG = zhng.NGNRGU
                INNER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine znnr ON NRNRGU = NGNRGU
                INNER JOIN EDW_PREPROD.dbo.LOOKUP_POLICY_ISSUANCE lkp ON lkp.SDCode = LTRIM(RTRIM(zuma.MAMANU))
                                                              + LTRIM(RTRIM(zuma.MAMASE))
                                                              + LTRIM(RTRIM(zuco.CORKRS))
                                                              + LTRIM(RTRIM(zuco.COSDSQ)) COLLATE Latin1_General_CI_AI
        WHERE   1 = 1
                AND ( ( zuma.MAMAPC LIKE '%casg%' )
                      OR ( zuma.MAMAPC LIKE '%casp%' )
                    )
                AND SKRECD = 'LIA'
                AND ( zuco.COCTCO = 'OCC' )
                AND LEFT(NRNRNR, 5) = 'PIS04';
		-- 04 prop
		UPDATE  lkp
        SET     ManuscriptEndorsementsAuthorized = CONVERT(VARCHAR(5), REPLACE(REPLACE(SUBSTRING(nrnrnr,
                                                              7,
                                                              LEN(nrnrnr) - 6),
                                                              'Y', 'Yes'), 'N',
                                                              'No'))
        FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
                INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section zusk ON SKMANU = MAMANU
                                                              AND SKMASE = MAMASE
                INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco ON zuma.MAMANU = zuco.COMANU
                                                              AND zuma.MAMASE = zuco.COMASE
                INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 zum0 ON zuco.COMANU = zum0.M0MANU
                                                              AND zuco.COMASE = zum0.M0MASE
                                                              AND zuco.COCVSQ = zum0.M0CVSQ
                INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 zumy ON zum0.M0EDSG = zumy.MYEDSG
                INNER JOIN SRC_GENIUS_DB.dbo.ZHNGDF00_NarrativeGroup zhng ON COCVNG = zhng.NGNRGU
                INNER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine znnr ON NRNRGU = NGNRGU
                INNER JOIN EDW_PREPROD.dbo.LOOKUP_POLICY_ISSUANCE lkp ON lkp.SDCode = LTRIM(RTRIM(zuma.MAMANU))
                                                              + LTRIM(RTRIM(zuma.MAMASE))
                                                              + LTRIM(RTRIM(zuco.CORKRS))
                                                              + LTRIM(RTRIM(zuco.COSDSQ)) COLLATE Latin1_General_CI_AI
        WHERE   1 = 1
                AND zuma.MAMAPC LIKE '%prop%' 
                AND SKRECD = 'F05'
                AND ( zuco.COCTCO = 'OCC' )
                AND LEFT(NRNRNR, 5) = 'PIS04';
		-- 04 cash
        UPDATE  lkp
        SET     ManuscriptEndorsementsAuthorized = CONVERT(VARCHAR(5), REPLACE(REPLACE(SUBSTRING(nrnrnr,
                                                              7,
                                                              LEN(nrnrnr) - 6),
                                                              'Y', 'Yes'), 'N',
                                                              'No'))
        FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
                INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section zusk ON SKMANU = MAMANU
                                                              AND SKMASE = MAMASE
                INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco ON zuma.MAMANU = zuco.COMANU
                                                              AND zuma.MAMASE = zuco.COMASE
                INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 zum0 ON zuco.COMANU = zum0.M0MANU
                                                              AND zuco.COMASE = zum0.M0MASE
                                                              AND zuco.COCVSQ = zum0.M0CVSQ
                INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 zumy ON zum0.M0EDSG = zumy.MYEDSG
                INNER JOIN SRC_GENIUS_DB.dbo.ZHNGDF00_NarrativeGroup zhng ON COCVNG = zhng.NGNRGU
                INNER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine znnr ON NRNRGU = NGNRGU
                INNER JOIN EDW_PREPROD.dbo.LOOKUP_POLICY_ISSUANCE lkp ON lkp.SDCode = LTRIM(RTRIM(zuma.MAMANU))
                                                              + LTRIM(RTRIM(zuma.MAMASE))
                                                              + LTRIM(RTRIM(zuco.CORKRS))
                                                              + LTRIM(RTRIM(zuco.COSDSQ)) COLLATE Latin1_General_CI_AI
        WHERE   1 = 1
                AND ( ( zuma.MAMAPC LIKE '%cash%' ) )
                AND SKRECD = 'LIA'
                AND ( zuco.COCTCO = 'DATA' )
                AND LEFT(NRNRNR, 5) = 'PIS04';
		
		-- 05 FFIssuanceEndorsementUsed
        UPDATE  lkp
        SET     FFIssuanceEndorsementUsed = CONVERT(VARCHAR(5), REPLACE(REPLACE(SUBSTRING(nrnrnr,
                                                              7,
                                                              LEN(nrnrnr) - 6),
                                                              'Y', 'Yes'), 'N',
                                                              'No'))
        FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
                INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section zusk ON SKMANU = MAMANU
                                                              AND SKMASE = MAMASE
                INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco ON zuma.MAMANU = zuco.COMANU
                                                              AND zuma.MAMASE = zuco.COMASE
                INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 zum0 ON zuco.COMANU = zum0.M0MANU
                                                              AND zuco.COMASE = zum0.M0MASE
                                                              AND zuco.COCVSQ = zum0.M0CVSQ
                INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 zumy ON zum0.M0EDSG = zumy.MYEDSG
                INNER JOIN SRC_GENIUS_DB.dbo.ZHNGDF00_NarrativeGroup zhng ON COCVNG = zhng.NGNRGU
                INNER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine znnr ON NRNRGU = NGNRGU
                INNER JOIN EDW_PREPROD.dbo.LOOKUP_POLICY_ISSUANCE lkp ON lkp.SDCode = LTRIM(RTRIM(zuma.MAMANU))
                                                              + LTRIM(RTRIM(zuma.MAMASE))
                                                              + LTRIM(RTRIM(zuco.CORKRS))
                                                              + LTRIM(RTRIM(zuco.COSDSQ)) COLLATE Latin1_General_CI_AI
        WHERE   1 = 1
                AND ( ( zuma.MAMAPC LIKE '%casg%' )
                      OR ( zuma.MAMAPC LIKE '%casp%' )
                    )
                AND SKRECD = 'LIA'
                AND ( zuco.COCTCO = 'OCC' )
                AND LEFT(NRNRNR, 5) = 'PIS05';
		-- 05 PROP
		       UPDATE  lkp
        SET     FFIssuanceEndorsementUsed = CONVERT(VARCHAR(5), REPLACE(REPLACE(SUBSTRING(nrnrnr,
                                                              7,
                                                              LEN(nrnrnr) - 6),
                                                              'Y', 'Yes'), 'N',
                                                              'No'))
        FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
                INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section zusk ON SKMANU = MAMANU
                                                              AND SKMASE = MAMASE
                INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco ON zuma.MAMANU = zuco.COMANU
                                                              AND zuma.MAMASE = zuco.COMASE
                INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 zum0 ON zuco.COMANU = zum0.M0MANU
                                                              AND zuco.COMASE = zum0.M0MASE
                                                              AND zuco.COCVSQ = zum0.M0CVSQ
                INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 zumy ON zum0.M0EDSG = zumy.MYEDSG
                INNER JOIN SRC_GENIUS_DB.dbo.ZHNGDF00_NarrativeGroup zhng ON COCVNG = zhng.NGNRGU
                INNER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine znnr ON NRNRGU = NGNRGU
                INNER JOIN EDW_PREPROD.dbo.LOOKUP_POLICY_ISSUANCE lkp ON lkp.SDCode = LTRIM(RTRIM(zuma.MAMANU))
                                                              + LTRIM(RTRIM(zuma.MAMASE))
                                                              + LTRIM(RTRIM(zuco.CORKRS))
                                                              + LTRIM(RTRIM(zuco.COSDSQ)) COLLATE Latin1_General_CI_AI
        WHERE   1 = 1
                AND zuma.MAMAPC LIKE '%prop%' 
                AND SKRECD = 'F05'
                AND ( zuco.COCTCO = 'OCC' )
                AND LEFT(NRNRNR, 5) = 'PIS05';

		-- 05 cash
        UPDATE  lkp
        SET     FFIssuanceEndorsementUsed = CONVERT(VARCHAR(5), REPLACE(REPLACE(SUBSTRING(nrnrnr,
                                                              7,
                                                              LEN(nrnrnr) - 6),
                                                              'Y', 'Yes'), 'N',
                                                              'No'))
        FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
                INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section zusk ON SKMANU = MAMANU
                                                              AND SKMASE = MAMASE
                INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco ON zuma.MAMANU = zuco.COMANU
                                                              AND zuma.MAMASE = zuco.COMASE
                INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 zum0 ON zuco.COMANU = zum0.M0MANU
                                                              AND zuco.COMASE = zum0.M0MASE
                                                              AND zuco.COCVSQ = zum0.M0CVSQ
                INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 zumy ON zum0.M0EDSG = zumy.MYEDSG
                INNER JOIN SRC_GENIUS_DB.dbo.ZHNGDF00_NarrativeGroup zhng ON COCVNG = zhng.NGNRGU
                INNER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine znnr ON NRNRGU = NGNRGU
                INNER JOIN EDW_PREPROD.dbo.LOOKUP_POLICY_ISSUANCE lkp ON lkp.SDCode = LTRIM(RTRIM(zuma.MAMANU))
                                                              + LTRIM(RTRIM(zuma.MAMASE))
                                                              + LTRIM(RTRIM(zuco.CORKRS))
                                                              + LTRIM(RTRIM(zuco.COSDSQ)) COLLATE Latin1_General_CI_AI
        WHERE   1 = 1
                AND ( ( zuma.MAMAPC LIKE '%cash%' ) )
                AND SKRECD = 'LIA'
                AND ( zuco.COCTCO = 'DATA' )
                AND LEFT(NRNRNR, 5) = 'PIS05';
		
		-- 06 PolicyReturnedforCorrections
        UPDATE  lkp
        SET     PolicyReturnedforCorrections = CONVERT(VARCHAR(5), REPLACE(REPLACE(SUBSTRING(nrnrnr,
                                                              7,
                                                              LEN(nrnrnr) - 6),
                                                              'Y', 'Yes'), 'N',
                                                              'No'))
        FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
                INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section zusk ON SKMANU = MAMANU
                                                              AND SKMASE = MAMASE
                INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco ON zuma.MAMANU = zuco.COMANU
                                                              AND zuma.MAMASE = zuco.COMASE
                INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 zum0 ON zuco.COMANU = zum0.M0MANU
                                                              AND zuco.COMASE = zum0.M0MASE
                                                              AND zuco.COCVSQ = zum0.M0CVSQ
                INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 zumy ON zum0.M0EDSG = zumy.MYEDSG
                INNER JOIN SRC_GENIUS_DB.dbo.ZHNGDF00_NarrativeGroup zhng ON COCVNG = zhng.NGNRGU
                INNER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine znnr ON NRNRGU = NGNRGU
                INNER JOIN EDW_PREPROD.dbo.LOOKUP_POLICY_ISSUANCE lkp ON lkp.SDCode = LTRIM(RTRIM(zuma.MAMANU))
                                                              + LTRIM(RTRIM(zuma.MAMASE))
                                                              + LTRIM(RTRIM(zuco.CORKRS))
                                                              + LTRIM(RTRIM(zuco.COSDSQ)) COLLATE Latin1_General_CI_AI
        WHERE   1 = 1
                AND ( ( zuma.MAMAPC LIKE '%casg%' )
                      OR ( zuma.MAMAPC LIKE '%casp%' )
                    )
                AND SKRECD = 'LIA'
                AND ( zuco.COCTCO = 'OCC' )
                AND LEFT(NRNRNR, 5) = 'PIS06';
		-- 06 PROP
		 UPDATE  lkp
        SET     PolicyReturnedforCorrections = CONVERT(VARCHAR(5), REPLACE(REPLACE(SUBSTRING(nrnrnr,
                                                              7,
                                                              LEN(nrnrnr) - 6),
                                                              'Y', 'Yes'), 'N',
                                                              'No'))
        FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
                INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section zusk ON SKMANU = MAMANU
                                                              AND SKMASE = MAMASE
                INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco ON zuma.MAMANU = zuco.COMANU
                                                              AND zuma.MAMASE = zuco.COMASE
                INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 zum0 ON zuco.COMANU = zum0.M0MANU
                                                              AND zuco.COMASE = zum0.M0MASE
                                                              AND zuco.COCVSQ = zum0.M0CVSQ
                INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 zumy ON zum0.M0EDSG = zumy.MYEDSG
                INNER JOIN SRC_GENIUS_DB.dbo.ZHNGDF00_NarrativeGroup zhng ON COCVNG = zhng.NGNRGU
                INNER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine znnr ON NRNRGU = NGNRGU
                INNER JOIN EDW_PREPROD.dbo.LOOKUP_POLICY_ISSUANCE lkp ON lkp.SDCode = LTRIM(RTRIM(zuma.MAMANU))
                                                              + LTRIM(RTRIM(zuma.MAMASE))
                                                              + LTRIM(RTRIM(zuco.CORKRS))
                                                              + LTRIM(RTRIM(zuco.COSDSQ)) COLLATE Latin1_General_CI_AI
        WHERE   1 = 1
                AND zuma.MAMAPC LIKE '%prop%' 
                AND SKRECD = 'F05'
                AND ( zuco.COCTCO = 'OCC' )
                AND LEFT(NRNRNR, 5) = 'PIS06';
		-- 06 cash
        UPDATE  lkp
        SET     PolicyReturnedforCorrections = CONVERT(VARCHAR(5), REPLACE(REPLACE(SUBSTRING(nrnrnr,
                                                              7,
                                                              LEN(nrnrnr) - 6),
                                                              'Y', 'Yes'), 'N',
                                                              'No'))
        FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
                INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section zusk ON SKMANU = MAMANU
                                                              AND SKMASE = MAMASE
                INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco ON zuma.MAMANU = zuco.COMANU
                                                              AND zuma.MAMASE = zuco.COMASE
                INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 zum0 ON zuco.COMANU = zum0.M0MANU
                                                              AND zuco.COMASE = zum0.M0MASE
                                                              AND zuco.COCVSQ = zum0.M0CVSQ
                INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 zumy ON zum0.M0EDSG = zumy.MYEDSG
                INNER JOIN SRC_GENIUS_DB.dbo.ZHNGDF00_NarrativeGroup zhng ON COCVNG = zhng.NGNRGU
                INNER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine znnr ON NRNRGU = NGNRGU
                INNER JOIN EDW_PREPROD.dbo.LOOKUP_POLICY_ISSUANCE lkp ON lkp.SDCode = LTRIM(RTRIM(zuma.MAMANU))
                                                              + LTRIM(RTRIM(zuma.MAMASE))
                                                              + LTRIM(RTRIM(zuco.CORKRS))
                                                              + LTRIM(RTRIM(zuco.COSDSQ)) COLLATE Latin1_General_CI_AI
        WHERE   1 = 1
                AND ( ( zuma.MAMAPC LIKE '%cash%' ) )
                AND SKRECD = 'LIA'
                AND ( zuco.COCTCO = 'DATA' )
                AND LEFT(NRNRNR, 5) = 'PIS06';
		
		-- 07 IssuanceComments
        UPDATE  lkp
        SET     IssuanceComments = CONVERT(VARCHAR(50), SUBSTRING(nrnrnr, 7,
                                                              LEN(nrnrnr) - 6))
        FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
                INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section zusk ON SKMANU = MAMANU
                                                              AND SKMASE = MAMASE
                INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco ON zuma.MAMANU = zuco.COMANU
                                                              AND zuma.MAMASE = zuco.COMASE
                INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 zum0 ON zuco.COMANU = zum0.M0MANU
                                                              AND zuco.COMASE = zum0.M0MASE
                                                              AND zuco.COCVSQ = zum0.M0CVSQ
                INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 zumy ON zum0.M0EDSG = zumy.MYEDSG
                INNER JOIN SRC_GENIUS_DB.dbo.ZHNGDF00_NarrativeGroup zhng ON COCVNG = zhng.NGNRGU
                INNER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine znnr ON NRNRGU = NGNRGU
                INNER JOIN EDW_PREPROD.dbo.LOOKUP_POLICY_ISSUANCE lkp ON lkp.SDCode = LTRIM(RTRIM(zuma.MAMANU))
                                                              + LTRIM(RTRIM(zuma.MAMASE))
                                                              + LTRIM(RTRIM(zuco.CORKRS))
                                                              + LTRIM(RTRIM(zuco.COSDSQ)) COLLATE Latin1_General_CI_AI
        WHERE   1 = 1
                AND ( ( zuma.MAMAPC LIKE '%casg%' )
                      OR ( zuma.MAMAPC LIKE '%casp%' )
                      OR ( zuma.MAMAPC LIKE '%prop%' )
                    )
                AND SKRECD = 'LIA'
                AND ( zuco.COCTCO = 'OCC' )
                AND LEFT(NRNRNR, 5) = 'PIS07';
		-- 07 PROP
		UPDATE  lkp
        SET     IssuanceComments = CONVERT(VARCHAR(50), SUBSTRING(nrnrnr, 7,
                                                              LEN(nrnrnr) - 6))
        FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
                INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section zusk ON SKMANU = MAMANU
                                                              AND SKMASE = MAMASE
                INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco ON zuma.MAMANU = zuco.COMANU
                                                              AND zuma.MAMASE = zuco.COMASE
                INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 zum0 ON zuco.COMANU = zum0.M0MANU
                                                              AND zuco.COMASE = zum0.M0MASE
                                                              AND zuco.COCVSQ = zum0.M0CVSQ
                INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 zumy ON zum0.M0EDSG = zumy.MYEDSG
                INNER JOIN SRC_GENIUS_DB.dbo.ZHNGDF00_NarrativeGroup zhng ON COCVNG = zhng.NGNRGU
                INNER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine znnr ON NRNRGU = NGNRGU
                INNER JOIN EDW_PREPROD.dbo.LOOKUP_POLICY_ISSUANCE lkp ON lkp.SDCode = LTRIM(RTRIM(zuma.MAMANU))
                                                              + LTRIM(RTRIM(zuma.MAMASE))
                                                              + LTRIM(RTRIM(zuco.CORKRS))
                                                              + LTRIM(RTRIM(zuco.COSDSQ)) COLLATE Latin1_General_CI_AI
        WHERE   1 = 1
                AND zuma.MAMAPC LIKE '%prop%' 
                AND SKRECD = 'F05'
                AND ( zuco.COCTCO = 'OCC' )
                AND LEFT(NRNRNR, 5) = 'PIS07';
		-- 07 cash
        UPDATE  lkp
        SET     IssuanceComments = CONVERT(VARCHAR(50), SUBSTRING(nrnrnr, 7,
                                                              LEN(nrnrnr) - 6))
        FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
                INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section zusk ON SKMANU = MAMANU
                                                              AND SKMASE = MAMASE
                INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco ON zuma.MAMANU = zuco.COMANU
                                                              AND zuma.MAMASE = zuco.COMASE
                INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 zum0 ON zuco.COMANU = zum0.M0MANU
                                                              AND zuco.COMASE = zum0.M0MASE
                                                              AND zuco.COCVSQ = zum0.M0CVSQ
                INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 zumy ON zum0.M0EDSG = zumy.MYEDSG
                INNER JOIN SRC_GENIUS_DB.dbo.ZHNGDF00_NarrativeGroup zhng ON COCVNG = zhng.NGNRGU
                INNER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine znnr ON NRNRGU = NGNRGU
                INNER JOIN EDW_PREPROD.dbo.LOOKUP_POLICY_ISSUANCE lkp ON lkp.SDCode = LTRIM(RTRIM(zuma.MAMANU))
                                                              + LTRIM(RTRIM(zuma.MAMASE))
                                                              + LTRIM(RTRIM(zuco.CORKRS))
                                                              + LTRIM(RTRIM(zuco.COSDSQ)) COLLATE Latin1_General_CI_AI
        WHERE   1 = 1
                AND ( ( zuma.MAMAPC LIKE '%cash%' ) )
                AND SKRECD = 'LIA'
                AND ( zuco.COCTCO = 'DATA' )
                AND LEFT(NRNRNR, 5) = 'PIS07';
		
		-- 08 IssuanceReasons
        UPDATE  lkp
        SET     IssuanceReasons = CASE WHEN SUBSTRING(nrnrnr, 7,
                                                      LEN(nrnrnr) - 6) = '0'
                                       THEN 'N/A'
                                       WHEN SUBSTRING(nrnrnr, 7,
                                                      LEN(nrnrnr) - 6) = '1'
                                       THEN 'AW Err: Spelling Err - Declaration Page'
                                       WHEN SUBSTRING(nrnrnr, 7,
                                                      LEN(nrnrnr) - 6) = '2'
                                       THEN 'AW Err: Spelling Err - Endorsement(s)'
                                       WHEN SUBSTRING(nrnrnr, 7,
                                                      LEN(nrnrnr) - 6) = '3'
                                       THEN 'AW Err: Spelling Err - Manuscript Endorsement(s)'
                                       WHEN SUBSTRING(nrnrnr, 7,
                                                      LEN(nrnrnr) - 6) = '4'
                                       THEN 'AW Err: Corr. to Endorsement Edition Dates'
                                       WHEN SUBSTRING(nrnrnr, 7,
                                                      LEN(nrnrnr) - 6) = '5'
                                       THEN 'AW Err: Corr. to Named Insured or Named Assured Address'
                                       WHEN SUBSTRING(nrnrnr, 7,
                                                      LEN(nrnrnr) - 6) = '6'
                                       THEN 'AW Err: Corr. to the Schedule of Underlying'
                                       WHEN SUBSTRING(nrnrnr, 7,
                                                      LEN(nrnrnr) - 6) = '7'
                                       THEN 'AW Err: Corr. to the Cancellation Days Provision'
                                       WHEN SUBSTRING(nrnrnr, 7,
                                                      LEN(nrnrnr) - 6) = '8'
                                       THEN 'AW Err: Other'
                                       WHEN SUBSTRING(nrnrnr, 7,
                                                      LEN(nrnrnr) - 6) = '9'
                                       THEN 'Broker Err: Removal of Follow Form Endorsement'
                                       WHEN SUBSTRING(nrnrnr, 7,
                                                      LEN(nrnrnr) - 6) = '10'
                                       THEN 'Broker Err: Update Schedule Pages'
                                       WHEN SUBSTRING(nrnrnr, 7,
                                                      LEN(nrnrnr) - 6) = '11'
                                       THEN 'Broker Err: Post-binding Change Request by Broker'
                                       WHEN SUBSTRING(nrnrnr, 7,
                                                      LEN(nrnrnr) - 6) = '12'
                                       THEN 'Broker Err: Amendment of Policy due to Changes in the Lead Policy'
                                       WHEN SUBSTRING(nrnrnr, 7,
                                                      LEN(nrnrnr) - 6) = '13'
                                       THEN 'Broker Err: Format Changes to Policy Request by Broker'
                                       WHEN SUBSTRING(nrnrnr, 7,
                                                      LEN(nrnrnr) - 6) = '14'
                                       THEN 'Broker Err: Other'
                                       ELSE ''
                                  END
        FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
                INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section zusk ON SKMANU = MAMANU
                                                              AND SKMASE = MAMASE
                INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco ON zuma.MAMANU = zuco.COMANU
                                                              AND zuma.MAMASE = zuco.COMASE
                INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 zum0 ON zuco.COMANU = zum0.M0MANU
                                                              AND zuco.COMASE = zum0.M0MASE
                                                              AND zuco.COCVSQ = zum0.M0CVSQ
                INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 zumy ON zum0.M0EDSG = zumy.MYEDSG
                INNER JOIN SRC_GENIUS_DB.dbo.ZHNGDF00_NarrativeGroup zhng ON COCVNG = zhng.NGNRGU
                INNER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine znnr ON NRNRGU = NGNRGU
                INNER JOIN EDW_PREPROD.dbo.LOOKUP_POLICY_ISSUANCE lkp ON lkp.SDCode = LTRIM(RTRIM(zuma.MAMANU))
                                                              + LTRIM(RTRIM(zuma.MAMASE))
                                                              + LTRIM(RTRIM(zuco.CORKRS))
                                                              + LTRIM(RTRIM(zuco.COSDSQ)) COLLATE Latin1_General_CI_AI
        WHERE   1 = 1
                AND ( ( zuma.MAMAPC LIKE '%casg%' )
                      OR ( zuma.MAMAPC LIKE '%casp%' )
                    )
                AND SKRECD = 'LIA'
                AND ( zuco.COCTCO = 'OCC' )
                AND LEFT(NRNRNR, 5) = 'PIS08';
		-- 08 PROP
		UPDATE  lkp
        SET     IssuanceReasons = CASE WHEN SUBSTRING(nrnrnr, 7,
                                                      LEN(nrnrnr) - 6) = '0'
                                       THEN 'N/A'
                                       WHEN SUBSTRING(nrnrnr, 7,
                                                      LEN(nrnrnr) - 6) = '1'
                                       THEN 'AW Err: Spelling Err - Declaration Page'
                                       WHEN SUBSTRING(nrnrnr, 7,
                                                      LEN(nrnrnr) - 6) = '2'
                                       THEN 'AW Err: Spelling Err - Endorsement(s)'
                                       WHEN SUBSTRING(nrnrnr, 7,
                                                      LEN(nrnrnr) - 6) = '3'
                                       THEN 'AW Err: Spelling Err - Manuscript Endorsement(s)'
                                       WHEN SUBSTRING(nrnrnr, 7,
                                                      LEN(nrnrnr) - 6) = '4'
                                       THEN 'AW Err: Corr. to Endorsement Edition Dates'
                                       WHEN SUBSTRING(nrnrnr, 7,
                                                      LEN(nrnrnr) - 6) = '5'
                                       THEN 'AW Err: Corr. to Named Insured or Named Assured Address'
                                       WHEN SUBSTRING(nrnrnr, 7,
                                                      LEN(nrnrnr) - 6) = '6'
                                       THEN 'AW Err: Corr. to the Schedule of Underlying'
                                       WHEN SUBSTRING(nrnrnr, 7,
                                                      LEN(nrnrnr) - 6) = '7'
                                       THEN 'AW Err: Corr. to the Cancellation Days Provision'
                                       WHEN SUBSTRING(nrnrnr, 7,
                                                      LEN(nrnrnr) - 6) = '8'
                                       THEN 'AW Err: Other'
                                       WHEN SUBSTRING(nrnrnr, 7,
                                                      LEN(nrnrnr) - 6) = '9'
                                       THEN 'Broker Err: Removal of Follow Form Endorsement'
                                       WHEN SUBSTRING(nrnrnr, 7,
                                                      LEN(nrnrnr) - 6) = '10'
                                       THEN 'Broker Err: Update Schedule Pages'
                                       WHEN SUBSTRING(nrnrnr, 7,
                                                      LEN(nrnrnr) - 6) = '11'
                                       THEN 'Broker Err: Post-binding Change Request by Broker'
                                       WHEN SUBSTRING(nrnrnr, 7,
                                                      LEN(nrnrnr) - 6) = '12'
                                       THEN 'Broker Err: Amendment of Policy due to Changes in the Lead Policy'
                                       WHEN SUBSTRING(nrnrnr, 7,
                                                      LEN(nrnrnr) - 6) = '13'
                                       THEN 'Broker Err: Format Changes to Policy Request by Broker'
                                       WHEN SUBSTRING(nrnrnr, 7,
                                                      LEN(nrnrnr) - 6) = '14'
                                       THEN 'Broker Err: Other'
                                       ELSE ''
                                  END
        FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
                INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section zusk ON SKMANU = MAMANU
                                                              AND SKMASE = MAMASE
                INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco ON zuma.MAMANU = zuco.COMANU
                                                              AND zuma.MAMASE = zuco.COMASE
                INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 zum0 ON zuco.COMANU = zum0.M0MANU
                                                              AND zuco.COMASE = zum0.M0MASE
                                                              AND zuco.COCVSQ = zum0.M0CVSQ
                INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 zumy ON zum0.M0EDSG = zumy.MYEDSG
                INNER JOIN SRC_GENIUS_DB.dbo.ZHNGDF00_NarrativeGroup zhng ON COCVNG = zhng.NGNRGU
                INNER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine znnr ON NRNRGU = NGNRGU
                INNER JOIN EDW_PREPROD.dbo.LOOKUP_POLICY_ISSUANCE lkp ON lkp.SDCode = LTRIM(RTRIM(zuma.MAMANU))
                                                              + LTRIM(RTRIM(zuma.MAMASE))
                                                              + LTRIM(RTRIM(zuco.CORKRS))
                                                              + LTRIM(RTRIM(zuco.COSDSQ)) COLLATE Latin1_General_CI_AI
        WHERE   1 = 1
                AND zuma.MAMAPC LIKE '%prop%' 
                AND SKRECD = 'F05'
                AND ( zuco.COCTCO = 'OCC' )
                AND LEFT(NRNRNR, 5) = 'PIS08';

		-- 08 cash
        UPDATE  lkp
        SET     IssuanceReasons = CASE WHEN SUBSTRING(nrnrnr, 7,
                                                      LEN(nrnrnr) - 6) = '0'
                                       THEN 'N/A'
                                       WHEN SUBSTRING(nrnrnr, 7,
                                                      LEN(nrnrnr) - 6) = '1'
                                       THEN 'AW Err: Spelling Err - Declaration Page'
                                       WHEN SUBSTRING(nrnrnr, 7,
                                                      LEN(nrnrnr) - 6) = '2'
                                       THEN 'AW Err: Spelling Err - Endorsement(s)'
                                       WHEN SUBSTRING(nrnrnr, 7,
                                                      LEN(nrnrnr) - 6) = '3'
                                       THEN 'AW Err: Spelling Err - Manuscript Endorsement(s)'
                                       WHEN SUBSTRING(nrnrnr, 7,
                                                      LEN(nrnrnr) - 6) = '4'
                                       THEN 'AW Err: Corr. to Endorsement Edition Dates'
                                       WHEN SUBSTRING(nrnrnr, 7,
                                                      LEN(nrnrnr) - 6) = '5'
                                       THEN 'AW Err: Corr. to Named Insured or Named Assured Address'
                                       WHEN SUBSTRING(nrnrnr, 7,
                                                      LEN(nrnrnr) - 6) = '6'
                                       THEN 'AW Err: Corr. to the Schedule of Underlying'
                                       WHEN SUBSTRING(nrnrnr, 7,
                                                      LEN(nrnrnr) - 6) = '7'
                                       THEN 'AW Err: Corr. to the Cancellation Days Provision'
                                       WHEN SUBSTRING(nrnrnr, 7,
                                                      LEN(nrnrnr) - 6) = '8'
                                       THEN 'AW Err: Other'
                                       WHEN SUBSTRING(nrnrnr, 7,
                                                      LEN(nrnrnr) - 6) = '9'
                                       THEN 'Broker Err: Removal of Follow Form Endorsement'
                                       WHEN SUBSTRING(nrnrnr, 7,
                                                      LEN(nrnrnr) - 6) = '10'
                                       THEN 'Broker Err: Update Schedule Pages'
                                       WHEN SUBSTRING(nrnrnr, 7,
                                                      LEN(nrnrnr) - 6) = '11'
                                       THEN 'Broker Err: Post-binding Change Request by Broker'
                                       WHEN SUBSTRING(nrnrnr, 7,
                                                      LEN(nrnrnr) - 6) = '12'
                                       THEN 'Broker Err: Amendment of Policy due to Changes in the Lead Policy'
                                       WHEN SUBSTRING(nrnrnr, 7,
                                                      LEN(nrnrnr) - 6) = '13'
                                       THEN 'Broker Err: Format Changes to Policy Request by Broker'
                                       WHEN SUBSTRING(nrnrnr, 7,
                                                      LEN(nrnrnr) - 6) = '14'
                                       THEN 'Broker Err: Other'
                                       ELSE ''
                                  END
        FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
                INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section zusk ON SKMANU = MAMANU
                                                              AND SKMASE = MAMASE
                INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco ON zuma.MAMANU = zuco.COMANU
                                                              AND zuma.MAMASE = zuco.COMASE
                INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 zum0 ON zuco.COMANU = zum0.M0MANU
                                                              AND zuco.COMASE = zum0.M0MASE
                                                              AND zuco.COCVSQ = zum0.M0CVSQ
                INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 zumy ON zum0.M0EDSG = zumy.MYEDSG
                INNER JOIN SRC_GENIUS_DB.dbo.ZHNGDF00_NarrativeGroup zhng ON COCVNG = zhng.NGNRGU
                INNER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine znnr ON NRNRGU = NGNRGU
                INNER JOIN EDW_PREPROD.dbo.LOOKUP_POLICY_ISSUANCE lkp ON lkp.SDCode = LTRIM(RTRIM(zuma.MAMANU))
                                                              + LTRIM(RTRIM(zuma.MAMASE))
                                                              + LTRIM(RTRIM(zuco.CORKRS))
                                                              + LTRIM(RTRIM(zuco.COSDSQ)) COLLATE Latin1_General_CI_AI
        WHERE   1 = 1
                AND ( ( zuma.MAMAPC LIKE '%cash%' ) )
                AND SKRECD = 'LIA'
                AND ( zuco.COCTCO = 'DATA' )
                AND LEFT(NRNRNR, 5) = 'PIS08';

		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id)
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     etl.dbo.DAY
                                       WHERE    today = 1
                                     )    

		/*Update etl_controller:*/
                       
        EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id						
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

        SET @vs_user_message = 'Error: Loading destination_table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

        EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	

