-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_GENIUS_TRADE_CREDIT


CREATE PROCEDURE dbo.usp_load_LOOKUP_GENIUS_TRADE_CREDIT
AS

 /*****************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_GENIUS_TRADE_CREDIT
	**		Desc:	This proc loads data into
	**          EDW_PREPROD.dbo.LOOKUP_GENIUS_TRADE_CREDIT.
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		03/06/2019	Tom Pickrell       Initial version.
	**		07/29/2022	Tom Pickrell       Use temp tables for optimization
	**
	******************************************************************************/
	
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
    SET NOCOUNT ON;
    SET ANSI_WARNINGS OFF;
	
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

                                  SELECT    SKMANU ,
                                            SKMASE ,
                                            COOGCU ,
                                            COCVA1
                                  INTO      #temp_polsecprem
                                  FROM      SRC_GENIUS_DB.dbo.ZUMADF00_Master mm
                                            INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section premsec ON premsec.SKMANU = mm.MAMANU
                                                              AND premsec.SKMASE = mm.MAMASE
                                            LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail premsecd ON premsec.SKMANU = premsecd.SFMANU
                                                              AND premsec.SKMASE = premsecd.SFMASE
                                                              AND premsec.SKRKRS = premsecd.SFRKRS
                                            LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage premcov ON premsecd.SFMANU = premcov.COMANU
                                                              AND premsecd.SFMASE = premcov.COMASE
                                                              AND premsecd.SFRKRS = premcov.CORKRS
                                                              AND premsecd.SFSDSQ = premcov.COSDSQ
                                  WHERE     premsec.SKRECD = 'POL'
                                            AND premcov.COCTCO = 'PREM'
                                            AND mm.MAMAC1 = 'c9'

                                  SELECT    SKMANU ,
                                            SKMASE ,
                                            COCVLA
                                  INTO      #temp_polsecagl
                                  FROM      SRC_GENIUS_DB.dbo.ZUMADF00_Master mm
                                            INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section premsec ON premsec.SKMANU = mm.MAMANU
                                                              AND premsec.SKMASE = mm.MAMASE
                                            LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail premsecd ON premsec.SKMANU = premsecd.SFMANU
                                                              AND premsec.SKMASE = premsecd.SFMASE
                                                              AND premsec.SKRKRS = premsecd.SFRKRS
                                            LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage premcov ON premsecd.SFMANU = premcov.COMANU
                                                              AND premsecd.SFMASE = premcov.COMASE
                                                              AND premsecd.SFRKRS = premcov.CORKRS
                                                              AND premsecd.SFSDSQ = premcov.COSDSQ
                                  WHERE     premsec.SKRECD = 'POL'
                                            AND premcov.COCTCO = 'AGL'
                                            AND mm.MAMAC1 = 'c9'

                                  SELECT    znn8.N8NACD ,
                                            znn8.N8AT05 ,
                                            znn8.N8AT29 ,
                                            znn8.N8AT30
                                  INTO      #temp_oblznn8
                                  FROM      SRC_GENIUS_DB..ZNN8DF00_AdditionalDetails znn8
                                            INNER JOIN ( SELECT
                                                              N8NACD ,
                                                              MAX(N8AT01) AS n8at01
                                                         FROM SRC_GENIUS_DB..ZNN8DF00_AdditionalDetails
                                                         GROUP BY N8NACD
                                                       ) znn8max ON znn8.N8NACD = znn8max.N8NACD
                                                              AND znn8max.n8at01 = znn8.N8AT01

        SELECT DISTINCT
                RTRIM(LTRIM(mst.MAPORF)) COLLATE Latin1_General_CI_AI AS PolicyNumber ,
				MAMAC1 as ProdDeptCode ,
                ISNULL(zhav.AVAVDS, 'Uncoded') AS ClassOfBusiness ,
                CONVERT(VARCHAR(20), NULL) AS ClassOfBusinessCode ,
                CONVERT(VARCHAR(50), NULL) AS TCLineOfBusiness ,
                CONVERT(VARCHAR(20), NULL) AS TCLineOfBusinessCode ,
                CONVERT(VARCHAR(50), NULL) AS Project ,
                CASE WHEN MYCO01 IS NULL THEN ''
                     ELSE MYCO01
                END AS ProjectCode ,
                CONVERT(DATETIME, NULL) AS RiskExpiry ,
                CONVERT(NUMERIC(18, 3), NULL) AS CreditPeriod_Days ,
                CONVERT(NUMERIC(18, 3), NULL) AS WaitingPeriod_Days ,
                CONVERT(NUMERIC(18, 3), NULL) AS RatePerAnnum ,
                CONVERT(NUMERIC(18, 3), NULL) AS WeightedAverageLife_Years ,
                ISNULL(polsecprem.COOGCU, '') AS OriginalCurrency ,
                CONVERT(NUMERIC(18, 3), ISNULL(polsecagl.COCVLA, 0)) LimitAmount ,
                ISNULL(area2.AAAADS, 'Uncoded') AS CountryOfSection ,
                ISNULL(obl.NINACD, '-9999') AS ObligorCode ,
                ISNULL(obl_det.NCLHNM, 'Uncoded') AS ObligorName ,
                ISNULL(oblarea.AAAADS, 'Uncoded') AS ObligorCountry ,
                CONVERT(DECIMAL, EDW_Staging.dbo.fnRemoveNonNumericCharacters(REPLACE(zubd.BDBDR1,
                                                              '.00', ''))) AS ObligorLimit ,					
-- default to orig currency when blank
                CASE WHEN SUBSTRING(LTRIM(RTRIM(zubd.BDBDR1)), 1, 3) IN (
                          'USD', 'GBP', 'EUR', 'SRD', 'CNY' )
                     THEN CONVERT(VARCHAR(50), SUBSTRING(LTRIM(RTRIM(zubd.BDBDR1)),
                                                         1, 3))
                     ELSE CONVERT(VARCHAR(50), ISNULL(polsecprem.COOGCU, ''))
                END AS ObligorLimitCurrencyCode ,
					
					-- Obligor NAIC and Type
                oblznn8.N8AT05 AS ObligorNAIC ,
                oblzhav.AVAVDS AS ObligorType ,
                ISNULL(gur.NINACD, '-9999') AS GuarantorCode ,
                ISNULL(gur_det.NCLHNM, 'Uncoded') AS GuarantorName ,
                ISNULL(gurarea.AAAADS, 'Uncoded') AS GuarantorCountry ,
                CONVERT(DECIMAL, 0) AS GuarantorLimit ,
                CONVERT(VARCHAR(50), NULL) AS GuarantorLimitCurrencyCode ,
                fullsec.SKMANU + fullsec.SKMASE + fullsec.SKRKRS COLLATE Latin1_General_CI_AI AS SectionCode ,
                secd.SFMANU + secd.SFMASE + secd.SFRKRS + secd.SFSDSQ COLLATE Latin1_General_CI_AI AS SectionDetailCode ,
                secd.SFSFTL AS sectionDetailName ,
                CONVERT(DECIMAL(15, 8), 0) AS obligor_limit_fx_to_usd ,
                CONVERT(DECIMAL(15, 8), 0) AS guarantor_limit_fx_to_usd
        INTO    #temp_tc
        FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master mst
                LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNADF00_Name asrdNme ON mst.MAPNSN = asrdNme.NANACD
                LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZHAVDF00_Value zhav ON AVVLCD = MAMA2W
                                                              AND MAMA2V = zhav.AVAVCD
                LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section sec ON mst.MAMANU = sec.SKMANU
                                                              AND mst.MAMASE = sec.SKMASE
                                                              AND sec.SKRECD LIKE 'A%'
                LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section fullsec ON mst.MAMANU = fullsec.SKMANU
                                                              AND mst.MAMASE = fullsec.SKMASE
                                                              AND fullsec.SKRECD <> 'POL'
                LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section sec2 ON mst.MAMANU = sec2.SKMANU
                                                              AND mst.MAMASE = sec2.SKMASE
                                                              AND sec2.SKRECD = 'LIA'
                LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail secd ON fullsec.SKMANU = secd.SFMANU
                                                              AND fullsec.SKMASE = secd.SFMASE
                                                              AND fullsec.SKRKRS = secd.SFRKRS
                LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZHAADF00_Area area2 ON area2.AAAACD = secd.SFA2CD
                LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage cov ON secd.SFMANU = cov.COMANU
                                                              AND secd.SFMASE = cov.COMASE
                                                              AND secd.SFRKRS = cov.CORKRS
                                                              AND secd.SFSDSQ = cov.COSDSQ
                                                              AND cov.COCTCO = 'DATA'
                LEFT OUTER JOIN #temp_polsecprem polsecprem ON polsecprem.SKMANU = MAMANU
                                                AND polsecprem.SKMASE = MAMASE
                LEFT OUTER JOIN #temp_polsecagl polsecagl ON polsecagl.SKMANU = MAMANU
                                               AND polsecagl.SKMASE = MAMASE
                LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 ced ON cov.COMANU = ced.M0MANU
                                                              AND cov.COMASE = ced.M0MASE
                                                              AND cov.CORKRS = ced.M0RKRS
                                                              AND cov.COSDSQ = ced.M0SDSQ
                                                              AND cov.COCVSQ = ced.M0CVSQ
                LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 ext ON ced.M0EDSG = ext.MYEDSG
                -- Obligor Details
                LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUNIDF00_NameInvolvement obl ON obl.NIMANU = MAMANU
                                                              AND obl.NIMASE = MAMASE
                                                              AND obl.NIRKRS = fullsec.SKRKRS
                                                              AND obl.NINUCD = 'OBL'
                LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNADF00_Name obln ON obl.NINACD = obln.NANACD
                LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNCDF00_CompanyDetail obl_det ON obl_det.NCNACD = obln.NANACD
                LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNZDF00_NametoAddress obln2 ON obln2.NZNACD = obln.NANACD
                LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNAQDF00_AddressHeader obln3 ON obln3.AQADCD = obln2.NZADCD
                LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZHAADF00_Area oblarea ON oblarea.AAAACD = obln3.AQA2CD
                LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUBDDF00_NameDetails zubd ON obl.NINACD = zubd.BDNACD
                                                              AND obl.NIISSQ = zubd.BDISSQ
				-- Obligor naic code and type
                LEFT OUTER JOIN #temp_oblznn8 oblznn8 ON oblznn8.N8NACD = obln.NANACD
                LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZHAVDF00_Value oblzhav ON oblzhav.AVVLCD = oblznn8.N8AT29
                                                              AND oblzhav.AVAVCD = oblznn8.N8AT30
				-- Guarantor Details
                LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUNIDF00_NameInvolvement gur ON gur.NIMANU = MAMANU
                                                              AND gur.NIMASE = MAMASE
                                                              AND gur.NIRKRS = fullsec.SKRKRS
                                                              AND gur.NINUCD = 'GUR'
				-- Jacques code															
                LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUBDDF00_NameDetails zubdgur ON gur.NINACD = zubdgur.BDNACD
                                                              AND LTRIM(RTRIM(zubdgur.BDBDR1)) = LTRIM(RTRIM(obl.NINACD))
                                                              + LTRIM(RTRIM(obl.NIISSQ))
                                                              OR LTRIM(RTRIM(zubdgur.BDBDR1)) = LTRIM(RTRIM(obl.NINACD))
                                                              AND gur.NIISSQ = zubdgur.BDISSQ
                LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNADF00_Name gurn ON gur.NINACD = gurn.NANACD
                LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNCDF00_CompanyDetail gur_det ON gur_det.NCNACD = gurn.NANACD
                LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNZDF00_NametoAddress gurn2 ON gurn2.NZNACD = gurn.NANACD
                LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNAQDF00_AddressHeader gurn3 ON gurn3.AQADCD = gurn2.NZADCD
                LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZHAADF00_Area gurarea ON gurarea.AAAACD = gurn3.AQA2CD

        TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_TRADECREDIT;

        INSERT INTO EDW_PREPROD.dbo.LOOKUP_TRADECREDIT
        SELECT 
                PolicyNumber ,
                ClassOfBusiness ,
                ClassOfBusinessCode ,
                TCLineOfBusiness ,
                TCLineOfBusinessCode ,
                Project ,
                ProjectCode ,
                RiskExpiry ,
                CreditPeriod_Days ,
                WaitingPeriod_Days ,
                RatePerAnnum ,
                WeightedAverageLife_Years ,
                OriginalCurrency ,
                LimitAmount ,
                CountryOfSection ,
                ObligorCode ,
                ObligorName ,
                ObligorCountry ,
                ObligorLimit ,					
                ObligorLimitCurrencyCode ,
                ObligorNAIC ,
                ObligorType ,
                GuarantorCode ,
                GuarantorName ,
                GuarantorCountry ,
                GuarantorLimit ,
                GuarantorLimitCurrencyCode ,
                SectionCode ,
                SectionDetailCode ,
                sectionDetailName ,
                obligor_limit_fx_to_usd ,
                guarantor_limit_fx_to_usd
        FROM    #temp_tc
        WHERE   ProdDeptCode = 'C9'
			
        TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_TRADECREDIT_LOBCOB;

        INSERT INTO EDW_PREPROD.dbo.LOOKUP_TRADECREDIT_LOBCOB
        SELECT	DISTINCT
                LTRIM(RTRIM(MAPORF)) AS PolicyNumber ,
                secd.SFC3CD AS LOB_CD ,	-- Line of Business Code
                clss3.C3C3DS AS LOB ,	-- Line of Business
                mst.MAMA2V AS COB_CD ,	-- Class of Business Code
                vlue.AVAVDS AS COB	-- Class of Business
        FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master mst
                LEFT JOIN SRC_GENIUS_DB.dbo.ZHAVDF00_Value vlue ON mst.MAMA2W = vlue.AVVLCD
                                                              AND mst.MAMA2V = vlue.AVAVCD
                INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section sec ON mst.MAMANU = sec.SKMANU
                                                              AND mst.MAMASE = sec.SKMASE
                INNER JOIN SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail secd ON sec.SKMANU = secd.SFMANU
                                                              AND sec.SKMASE = secd.SFMASE
                                                              AND sec.SKRKRS = secd.SFRKRS
                LEFT JOIN SRC_GENIUS_DB.dbo.ZHC3DF00_Class3 clss3 ON secd.SFC3CD = clss3.C3C3CD
        WHERE   sec.SKRECD = 'POL'
                AND ( sec.SKSEPD = 'CASTC'
                      OR sec.SKSEPD = 'CASTCQ'
                    );
        UPDATE  lkp
        SET     TCLineOfBusiness = ISNULL(lc.LOB, 'Uncoded') ,
                TCLineOfBusinessCode = ISNULL(lc.LOB_CD, '-9999') ,
                ClassOfBusiness = ISNULL(lc.COB, 'Uncoded') ,
                ClassOfBusinessCode = ISNULL(lc.COB_CD, '-9999')
        FROM    EDW_PREPROD.dbo.LOOKUP_TRADECREDIT lkp
                INNER JOIN EDW_PREPROD.dbo.LOOKUP_TRADECREDIT_LOBCOB lc ON lc.PolicyNumber = lkp.PolicyNumber COLLATE DATABASE_DEFAULT;

        TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_TRADECREDIT_PROJECT;

        INSERT INTO EDW_PREPROD.dbo.LOOKUP_TRADECREDIT_PROJECT
        SELECT	DISTINCT
                LTRIM(RTRIM(MAPORF)) AS PolicyNumber ,
                ext.MYEDSG AS Project_Code ,	-- Project Code 	
                ISNULL(cdvlue.CVV235, 'Uncoded') AS Project ,	-- Project
                CASE WHEN ext.MYEDD4 = '0' THEN NULL
                     ELSE EDW_Staging.dbo.udfOconv(ext.MYEDD4)
                END AS RiskExpiry ,	-- Project Code 	
                ext.MYENU1 AS CreditPeriod_Days ,	-- Project
                ext.MYENU2 AS WaitingPeriod_Days ,
                CONVERT(NUMERIC(18, 3), ext.MYENU3) AS RatePerAnnum ,
                CONVERT(NUMERIC(18, 3), ext.MYENU4) AS WeightedAverageLife_Years
        FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master mst
                INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section sec ON mst.MAMANU = sec.SKMANU
                                                              AND mst.MAMASE = sec.SKMASE
                INNER JOIN SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail secd ON sec.SKMANU = secd.SFMANU
                                                              AND sec.SKMASE = secd.SFMASE
                                                              AND sec.SKRKRS = secd.SFRKRS
                INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage cov ON secd.SFMANU = cov.COMANU
                                                              AND secd.SFMASE = cov.COMASE
                                                              AND secd.SFRKRS = cov.CORKRS
                                                              AND secd.SFSDSQ = cov.COSDSQ
                LEFT JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 ced ON cov.COMANU = ced.M0MANU
                                                            AND cov.COMASE = ced.M0MASE
                                                            AND cov.CORKRS = ced.M0RKRS
                                                            AND cov.COSDSQ = ced.M0SDSQ
                                                            AND cov.COCVSQ = ced.M0CVSQ
                LEFT JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 ext ON ced.M0EDSG = ext.MYEDSG
                LEFT JOIN SRC_GENIUS_DB.dbo.ZHCVDF00 cdvlue ON ext.MYCO01 = cdvlue.CVV243
                                                              AND cdvlue.CVVG01 = 'PR'
                LEFT JOIN SRC_GENIUS_DB.dbo.ZHAVDF00_Value vlue ON mst.MAMA2W = vlue.AVVLCD
                                                              AND mst.MAMA2V = vlue.AVAVCD
                LEFT JOIN SRC_GENIUS_DB.dbo.ZHC3DF00_Class3 clss3 ON secd.SFC3CD = clss3.C3C3CD
        WHERE   sec.SKRECD = 'POL'
                AND cov.COCTCO = 'DATA'
                AND ( sec.SKSEPD = 'CASTC'
                      OR sec.SKSEPD = 'CASTCQ'
                    );
				 
				 -- update
        UPDATE  lkp
        SET     Project = ISNULL(lc.Project, 'Uncoded') ,
                ProjectCode = ISNULL(lc.Project_Code, '-9999') ,
                RiskExpiry = lc.RiskExpiry ,
                CreditPeriod_Days = ISNULL(lc.CreditPeriod_Days, 0) ,
                WaitingPeriod_Days = ISNULL(lc.WaitingPeriod_Days, 0) ,
                RatePerAnnum = ISNULL(lc.RatePerAnnum, 0) ,
                WeightedAverageLife_Years = ISNULL(lc.WeightedAverageLife_Years,
                                                   0)
        FROM    EDW_PREPROD.dbo.LOOKUP_TRADECREDIT lkp
                INNER JOIN EDW_PREPROD.dbo.LOOKUP_TRADECREDIT_PROJECT lc ON lc.PolicyNumber = lkp.PolicyNumber COLLATE DATABASE_DEFAULT;

				-- Limits
        TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_TRADECREDIT_LIMITS;

        INSERT INTO EDW_PREPROD.dbo.LOOKUP_TRADECREDIT_LIMITS
        SELECT  MAPORF PolicyNumber ,
                NIMANU + NIMASE + NIRKRS AS SectionCode ,
                NINACD AS NameCode ,
                NINUCD AS NameInvolvement ,
                CASE WHEN NINUCD = 'OBL' THEN SUBSTRING(NRNRNR, 1, 3)
                END AS ObligorLimitCurrencyCode ,
                CASE WHEN NINUCD = 'OBL'
                          AND LEN(NRNRNR) > 4
                     THEN SUBSTRING(NRNRNR, 5, LEN(NRNRNR) - 4)
                END AS ObligorLimit ,
                CASE WHEN NINUCD = 'GUR' THEN SUBSTRING(NRNRNR, 1, 3)
                END AS GuarantorLimitCurrencyCode ,
                CASE WHEN NINUCD = 'GUR'
                          AND LEN(NRNRNR) > 4
                     THEN SUBSTRING(NRNRNR, 5, LEN(NRNRNR) - 4)
                END AS GuarantorLimit ,
                *
        FROM    SRC_GENIUS_DB.dbo.ZUNIDF00_NameInvolvement zuni
                INNER JOIN SRC_GENIUS_DB.dbo.ZHNGDF00_NarrativeGroup zhng ON NINRGU = NGNRGU
                INNER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine znnr ON NGNRGU = NRNRGU
                INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section ON SKMANU = NIMANU
                                                              AND NIMASE = SKMASE
                                                              AND SKRKRS = NIRKRS
                INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master ON MAMANU = SKMANU
                                                              AND NIMASE = SKMASE
        WHERE   NINUCD IN ( 'OBL', 'GUR' )
        ORDER BY 1 ,
                2 ,
                3;         
			
			
			-- update
        UPDATE  lkp
        SET     ObligorLimit = ISNULL(REPLACE(REPLACE(REPLACE(REPLACE(lc.ObligorLimit,
                                                              '.00', ''), ',',
                                                              ''), '.', ''),
                                              '$', ''), 0) ,
                ObligorLimitCurrencyCode = ISNULL(lc.ObligorLimitCurrencyCode,
                                                  '-9999')
        FROM    EDW_PREPROD.dbo.LOOKUP_TRADECREDIT lkp
                INNER JOIN EDW_PREPROD.dbo.LOOKUP_TRADECREDIT_LIMITS lc ON lc.PolicyNumber = lkp.PolicyNumber COLLATE DATABASE_DEFAULT
                                                              AND lc.NameCode = lkp.ObligorCode
                                                              AND lc.NameInvolvement = 'OBL'
                                                              AND lc.SectionCode = lkp.SectionCode COLLATE DATABASE_DEFAULT; 
			
			
        UPDATE  lkp
        SET     GuarantorLimit = ISNULL(REPLACE(REPLACE(REPLACE(REPLACE(lc.GuarantorLimit,
                                                              '.00', ''), ',',
                                                              ''), '.', ''),
                                                '$', ''), 0) ,
                GuarantorLimitCurrencyCode = ISNULL(lc.GuarantorLimitCurrencyCode,
                                                    '-9999')
        FROM    EDW_PREPROD.dbo.LOOKUP_TRADECREDIT lkp
                INNER JOIN EDW_PREPROD.dbo.LOOKUP_TRADECREDIT_LIMITS lc ON lc.PolicyNumber = lkp.PolicyNumber COLLATE DATABASE_DEFAULT
                                                              AND lc.NameCode = lkp.GuarantorCode
                                                              AND lc.NameInvolvement = 'GUR'
                                                              AND lc.SectionCode = lkp.SectionCode COLLATE DATABASE_DEFAULT; 

			-- FX
        TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_TRADECREDIT_RATES;

        INSERT INTO EDW_PREPROD.dbo.LOOKUP_TRADECREDIT_RATES
        SELECT DISTINCT
                MAPORF PolicyNumber ,
                COOGCU CurrencyCode ,
                COEAEA ExchangeRate
        FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
                INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco ON MAMANU = COMANU
                                                              AND MAMASE = COMASE
                                                              AND COCTCO = 'OCC';
			-- Obligor Limits
        UPDATE  tc
        SET     obligor_limit_fx_to_usd = rr.ExchangeRate
        FROM    EDW_PREPROD.dbo.LOOKUP_TRADECREDIT tc
                INNER JOIN EDW_PREPROD.dbo.LOOKUP_TRADECREDIT_RATES rr ON rr.PolicyNumber = tc.PolicyNumber  COLLATE DATABASE_DEFAULT
                                                              AND rr.CurrencyCode = tc.ObligorLimitCurrencyCode  COLLATE DATABASE_DEFAULT; 
			
			-- Guarantor Limits
        UPDATE  tc
        SET     guarantor_limit_fx_to_usd = rr.ExchangeRate
        FROM    EDW_PREPROD.dbo.LOOKUP_TRADECREDIT tc
                INNER JOIN EDW_PREPROD.dbo.LOOKUP_TRADECREDIT_RATES rr ON rr.PolicyNumber = tc.PolicyNumber  COLLATE DATABASE_DEFAULT
                                                              AND rr.CurrencyCode = tc.ObligorLimitCurrencyCode  COLLATE DATABASE_DEFAULT; 
			
			-- Currency Codes
        UPDATE  tc
        SET     OriginalCurrency = mc.ORIG_CURR_CD
        FROM    EDW_PREPROD.dbo.LOOKUP_TRADECREDIT tc
                INNER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY mc ON mc.OLD_ORIG_CURR_CD = tc.OriginalCurrency   COLLATE DATABASE_DEFAULT
                                                              AND mc.END_DATE = '12/31/9999';
			
        UPDATE  tc
        SET     ObligorLimitCurrencyCode = mc.ORIG_CURR_CD
        FROM    EDW_PREPROD.dbo.LOOKUP_TRADECREDIT tc
                INNER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY mc ON mc.OLD_ORIG_CURR_CD = tc.ObligorLimitCurrencyCode   COLLATE DATABASE_DEFAULT
                                                              AND mc.END_DATE = '12/31/9999';
			
        UPDATE  tc
        SET     GuarantorLimitCurrencyCode = ISNULL(mc.ORIG_CURR_CD, '-9999')
        FROM    EDW_PREPROD.dbo.LOOKUP_TRADECREDIT tc
                INNER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY mc ON mc.OLD_ORIG_CURR_CD = tc.GuarantorLimitCurrencyCode   COLLATE DATABASE_DEFAULT
                                                              AND mc.END_DATE = '12/31/9999';
			
        UPDATE  EDW_PREPROD.dbo.LOOKUP_TRADECREDIT
        SET     ObligorLimitCurrencyCode = '-9999'
        WHERE   ObligorLimitCurrencyCode IS NULL;
			
        UPDATE  EDW_PREPROD.dbo.LOOKUP_TRADECREDIT
        SET     GuarantorLimitCurrencyCode = '-9999'
        WHERE   GuarantorLimitCurrencyCode IS NULL;
			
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

