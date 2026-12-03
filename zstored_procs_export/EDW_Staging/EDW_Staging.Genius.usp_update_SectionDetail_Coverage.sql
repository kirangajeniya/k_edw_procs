-- Database: EDW_Staging
-- Schema: Genius
-- Procedure: usp_update_SectionDetail_Coverage



CREATE PROCEDURE [Genius].[usp_update_SectionDetail_Coverage]
AS 

  /*****************************************************************************
            **   Name:  [genius].[usp_update_SectionDetail_Coverage]
            **   Desc:     updates table
            **   Tables:   EDW_Staging.genius.Coverage 
            **			EDW_Staging.genius.SectionDetail          
            **
            **    Date:			Author:             Description:
            **    ----------    ------------        ---------------------------------------
            **    9Jan2012    Suzanne Hirbour       Conversion from legacy .sql file
            **    16Aug2016   Tom Quinn				Update Original Currency Logic
            **    23Aug2022   Sonal Pathak			SD-181230 Updates to logic for 100 percent premium fields
            **    2023-09-14  ststeedman            SD-240288 Amounts Receivable Days Overdue Sort With UMR and SIF OIF report is not showing all of the correct information
            **    									Removed update of account_description
 ******************************************************************************/

    SET NOCOUNT ON;
	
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
        @vs_object_name VARCHAR(50);

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN TRY 
                                
/*
--can't find anywhere this is used
TRUNCATE table EDW_Staging.genius.MAP_Coverage_AltExposureBase

-- ===================  Insert records into Table
INSERT INTO EDW_Staging.genius.MAP_Coverage_AltExposureBase
	(sectiondetailcode
	 ,coveragecode
	 , AltExpBase)
SELECT rtrim(sectiondetailcode) --as sectiondetailcode
		, rtrim(coveragecode) --as coveragecode 
		, rtrim(ZHAV_Code2.AVAVDS) --AS AltExpBase
FROM         EDW_Staging.genius.Coverage cov 
				INNER JOIN  src_genius_db.dbo.ZHAVDF00_Value ZHAV_Code2 
					ON cov.COV_EXT_CD_2 = ZHAV_Code2.AVAVCD
WHERE CoverageType = 'Extra Policy Data'
		AND (ZHAV_Code2.AVVLCD = 'AE')
*/

-- ===================  Update Code
Update EDW_Staging.genius.Coverage 
	set COV_EXT_CD_2 = rtrim(ZHAV_Code2.AVAVDS)
FROM    EDW_Staging.genius.SectionDetail sd 
			INNER JOIN EDW_Staging.genius.Coverage cov 
				ON sd.SectionDetailCode = cov.SectionDetailCode 
			INNER JOIN  src_genius_db.dbo.ZHAVDF00_Value ZHAV_Code2 
				ON cov.COV_EXT_CD_2 = ZHAV_Code2.AVAVCD
WHERE     (cov.CoverageType = 'Extra Policy Data') 
			AND (NOT (ZHAV_Code2.AVAVDS IS NULL))
			AND (ZHAV_Code2.AVVLCD = 'AE')
			
			
-- ==== UPDATE ALT ExposureUnits ENDS ******************************

--TRUNCATE TABLE ##Coverage_Current

            IF EXISTS ( SELECT  *
                        FROM    tempdb.dbo.sysobjects
                        WHERE   id = OBJECT_ID('tempdb.dbo.##Coverage_Current') )
                DROP TABLE ##Coverage_Current;

/*
INSERT  INTO [EDW_Staging].[Genius].[##Coverage_Current]
        ( [PolicyCode] ,
          [SectionCode] ,
          [SectionDetailCode] ,
          [CoverageCode] ,
          [CoverageSeq] ,
          [CoverageEndorsementNumber] ,
          [CoverageName] ,
          [CoverageCategory] ,
          [CoverageType] ,
          [CoverageEndorsementStartDate] ,
          [CoverageEndorsementEndDate] ,
          [Kalido_TransactionDateTime] ,
          [CoverageOrigCurrency] ,
          [Deductible1Currency] ,
          [Deductible2Currency] ,
          [PremiumRate] ,
          [Premium] ,
          [PremiumUSD] ,
          [ExchangeRate] ,
          [RatingBasisAmount] ,
          [LimitAmount] ,
          [LimitAmountUSD] ,
          [Deductible1] ,
          [Deductible1USD] ,
          [Deductible2] ,
          [Deductible2USD] ,
          [COV_FLG_1] ,
          [COV_FLG_2] ,
          [COV_FLG_3] ,
          [COV_NBR_1] ,
          [COV_EXT_CD_1] ,
          [COV_EXT_CD_2] ,
          [COV_EXT_DT_1] ,
          [COV_EXT_DT_2] ,
          [COV_EXT_DT_3] ,
          [COV_EXT_DT_4] ,
          [COV_EXT_NBR_1] ,
          [COV_EXT_NBR_2] ,
          [COV_EXT_NBR_3] ,
          [COV_EXT_NBR_4] ,
          [COV_EXT_NBR_5] ,
          [COV_EXT_NBR_6] ,
          [COV_NARTVE] ,
          [COV_EXT_REF_1] ,
          [COV_EXT_REF_2] ,
          [ProductCode] ,
          [Cov_Poll_CD] ,
          [Cov_Industry_Class]
        )
        */
        SELECT  Coverage.PolicyCode ,
                Coverage.SectionCode ,
                Coverage.SectionDetailCode ,
                Coverage.CoverageCode ,
                RIGHT(Coverage.CoverageCode, 3) AS CoverageSeq ,
                Coverage.CoverageEndorsementNumber ,
                Coverage.CoverageName ,
                Coverage.CoverageCategory ,
                Coverage.CoverageType ,
                Coverage.CoverageEndorsementStartDate ,
                Coverage.CoverageEndorsementEndDate ,
                Coverage.Kalido_TransactionDateTime ,
                Coverage.CoverageOrigCurrency ,
                Coverage.Deductible1Currency ,
                Coverage.Deductible2Currency ,
                Coverage.PremiumRate ,
                Coverage.Premium ,
                Coverage.PremiumUSD ,
                Coverage.ExchangeRate ,
                Coverage.RatingBasisAmount ,
                Coverage.LimitAmount ,
                Coverage.LimitAmountUSD ,
                Coverage.Deductible1 ,
                Coverage.Deductible1USD ,
                Coverage.Deductible2 ,
                Coverage.Deductible2USD ,
                Coverage.COV_FLG_1 ,
                Coverage.COV_FLG_2 ,
                Coverage.COV_FLG_3 ,
                Coverage.COV_NBR_1 ,
                Coverage.COV_EXT_CD_1 ,
                Coverage.COV_EXT_CD_2 ,
                Coverage.COV_EXT_DT_1 ,
                Coverage.COV_EXT_DT_2 ,
                Coverage.COV_EXT_DT_3 ,
                Coverage.COV_EXT_DT_4 ,
                Coverage.COV_EXT_NBR_1 ,
                Coverage.COV_EXT_NBR_2 ,
                Coverage.COV_EXT_NBR_3 ,
                Coverage.COV_EXT_NBR_4 ,
                Coverage.COV_EXT_NBR_5 ,
                Coverage.COV_EXT_NBR_6 ,
                Coverage.COV_NARTVE ,
                Coverage.COV_EXT_REF_1 ,
                Coverage.COV_EXT_REF_2 ,
                Coverage.COV_ProductCode AS ProductCode ,
                Coverage.COV_POLL_CD AS Cov_Poll_CD ,
                Coverage.COV_IND_CLASS AS Cov_Industry_Class
        INTO    ##Coverage_Current
        FROM    EDW_Staging.Genius.Coverage
                INNER JOIN ( SELECT CoverageCode ,
                                    MAX(CoverageEndorsementNumber) AS MaxCovEndorsNum
                             FROM   EDW_Staging.Genius.Coverage
                             GROUP BY CoverageCode
                           ) der_Max ON der_Max.CoverageCode = EDW_Staging.Genius.Coverage.CoverageCode
                                        AND der_Max.MaxCovEndorsNum = EDW_Staging.Genius.Coverage.CoverageEndorsementNumber

						
CREATE NONCLUSTERED INDEX [idx_sd_coverage] ON ##Coverage_Current
(
	[CoverageType] ASC
)
INCLUDE ( [SectionDetailCode],[COV_FLG_1],[COV_FLG_2],[COV_FLG_3])
                   

IF EXISTS (   SELECT *
            FROM tempdb.dbo.sysobjects
            WHERE id = OBJECT_ID('tempdb.dbo.##GeniusSections'))
BEGIN
	DROP TABLE ##GeniusSections;
END

/*
	SD-181230 - new breakdown of premium amounts to correct issue where amounts were being rolled up into one section detail record and zeroed out in the other
*/
;WITH CTE_GeniusSections AS
(
	SELECT (zuco.COMANU + zuco.COMASE + zuco.CORKRS + zuco.COSDSQ) AS Section_Detail_Code, zuco.COMANU, zuco.COMASE, zuma.MAPORF,
		   --******************************************************************************************AWAC Share
		   (
			   SELECT TOP 1 
					  zumy.MYENU1
			   FROM SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco1
				   LEFT JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 zum0
					   ON (
							  zuco1.COMANU = zum0.M0MANU
							  AND zuco1.COMASE = zum0.M0MASE
							  AND zuco1.COSDSQ = zum0.M0SDSQ
							  AND zuco1.COCVSQ = zum0.M0CVSQ
						  )
				   LEFT JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 zumy
					   ON (zum0.M0EDSG = zumy.MYEDSG)
			   WHERE zuco1.COCTCO = 'OCC'
					 AND (zuco1.COMANU = zuco.COMANU)
					 AND (zuco1.COMASE = zuco.COMASE)
		   ) AS AWAC_Percent,
		   --******************************************************************************************LIMITS
		   -- Limit Currency
		   (
			   SELECT TOP 1 zuco1.COOGCU
			   FROM SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco1
			   WHERE zuco1.COMANU = zuco.COMANU
					 AND zuco1.COMASE = zuco.COMASE
					 AND zuco1.COSDSQ = zuco.COSDSQ
					 AND zuco1.COCTCO = 'OCC'
		   ) AS Limit_Currency,
		   (
			   SELECT TOP 1 zuco1.COEAEA
			   FROM SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco1
			   WHERE zuco1.COMANU = zuco.COMANU
					 AND zuco1.COMASE = zuco.COMASE
					 AND zuco1.COSDSQ = zuco.COSDSQ
					 AND zuco1.COCTCO = 'OCC'
		   ) AS Limit_FX_Rate,
		   -- AWAC GL (Limits)
		   CASE zuco.COCTCO
			   WHEN 'OCC' THEN
				   zuco.COCVLA
			   ELSE
				   0
		   END AS AWAC_GL,
		   -- 100% Limit (Limits)
		   CASE zuco.COCTCO
			   WHEN 'OCC' THEN
				   zuco.COXSAM
			   ELSE
				   0
		   END AS Limit_100p,
		   -- Attachment (Limits)
		   CASE zuco.COCTCO
			   WHEN 'OCC' THEN
				   zuco.CORAAM
			   ELSE
				   0
		   END AS Attachment,
		   -- EML (Limits)
		   CASE zuco.COCTCO
			   WHEN 'PML' THEN
				   zuco.COCVLA
			   ELSE
				   0
		   END AS EML,
		   --******************************************************************************************AMOUNTS
		   -- Premium Currency
		   (
			   SELECT TOP 1 zuco1.COOGCU
			   FROM SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco1
			   WHERE zuco1.COMANU = zuco.COMANU
					 AND zuco1.COMASE = zuco.COMASE
					 AND zuco1.COSDSQ = zuco.COSDSQ
					 AND zuco1.COCTCO = 'PREM'
		   ) AS Premium_Currency,
		   (
			   SELECT TOP 1 zuco1.COEAEA
			   FROM SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco1
			   WHERE zuco1.COMANU = zuco.COMANU
					 AND zuco1.COMASE = zuco.COMASE
					 AND zuco1.COSDSQ = zuco.COSDSQ
					 AND zuco1.COCTCO = 'PREM'
		   ) AS Premium_FX_Rate,
		   -- Excluding Terrorism
		   CASE zuco.COCTCO
			   WHEN 'TERR' THEN
				   zuco.COCVLA
			   ELSE
				   0
		   END AS Exc_Terr_100p_Prem,
		   CASE zuco.COCTCO
			   WHEN 'TERR' THEN
				   zuco.COXSAM
			   ELSE
				   0
		   END AS Exc_Terr_AWAC_Prem_DB,
		   CASE zuco.COCTCO
			   WHEN 'TERR' THEN
				   zuco.COCVLA * 0.05
			   ELSE
				   0
		   END AS Exc_Terr_AWAC_Prem_UI,
		   -- Terrorism Only
		   CASE zuco.COCTCO
			   WHEN 'TERR' THEN
				   zuco.CORAAM
			   ELSE
				   0
		   END AS Terr_100p_Prem,
		   CASE zuco.COCTCO
			   WHEN 'TERR' THEN
				   zuco.COCVA1
			   ELSE
				   0
		   END AS Terr_AWAC_Prem_DB,
		   CASE zuco.COCTCO
			   WHEN 'TERR' THEN
				   zuco.CORAAM * 0.05
			   ELSE
				   0
		   END AS Terr_AWAC_Prem_UI,
		   -- TOTAL of Both
		   CASE zuco.COCTCO
			   WHEN 'OCC' THEN
				   CASE WHEN zuco.COCVA1 = -9999.99 THEN 0 ELSE zuco.COCVA1 END
			   ELSE
				   0
		   END AS Total_100p_Prem,
		   CASE zuco.COCTCO
			   WHEN 'PREM' THEN
				   zuco.COCVA1
			   ELSE
				   0
		   END AS Total_AWAC_Prem
	FROM SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
		INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco
			ON (zuco.COMANU = zuma.MAMANU)
			   AND (zuco.COMASE = zuma.MAMASE)
	WHERE zuco.COCTCO IN ( 'PREM', 'OCC', 'PML', 'TERR' )
	--      AND zuma.MAPORF = 'P058775/003'
	AND EXISTS (SELECT * FROM EDW_Staging.genius.SectionDetail AS sect WHERE sect.SectionDetailCode = (zuco.COMANU + zuco.COMASE + zuco.CORKRS + zuco.COSDSQ))
)
SELECT Section_Detail_Code, MAX(COMANU) AS COMANU, MAX(COMASE) AS COMASE, MAX(MAPORF) AS Plcy_Nbr, MAX(AWAC_Percent) AS AWAC_Per_Total, MAX(Limit_FX_Rate) AS Limit_FX_Rate,
	SUM(AWAC_GL) AS Total_AWAC_G_Lim, MAX(Premium_Currency) AS OriginalCurrency,
	SUM(Total_100p_Prem) AS Total_100p_Prem, SUM(AWAC_GL * Limit_FX_Rate) AS Gross_Limit_USD, SUM(Total_100p_Prem * Premium_FX_Rate) AS Total_100_Prem_USD,
	SUM(Total_AWAC_Prem) AS Total_AWAC_Prem_Orig, SUM(Total_AWAC_Prem * Premium_FX_Rate) AS Total_AWAC_Prem_USD, COUNT(*) AS Total_No_of_layers
INTO ##GeniusSections
FROM CTE_GeniusSections
GROUP BY Section_Detail_Code;

IF EXISTS (   SELECT *
            FROM tempdb.dbo.sysobjects
            WHERE id = OBJECT_ID('tempdb.dbo.##tmp_awacPct'))
BEGIN
	DROP TABLE ##tmp_awacPct;
END

select temp_query.* into ##tmp_awacPct 
FROM (
								   SELECT   MAPORF COLLATE Latin1_General_CI_AI PolicyNumber ,
											MAMANU + MAMASE PolicyCode ,
											SFMANU + SFMASE + SFRKRS + SFSDSQ SectionDetailCode ,
											MAX(zumy.MYENU1) AS AWAC_PCT ,
											MAMAPC ,
											MAX(zuco.COCTCO) AS COCTCO ,
											MIN(zuco.COCTCO) AS COCTCOMIN ,
											MAX(zumy.MYEDDC) MYEDDC ,
											MIN(zumy.MYEDDC) MYEDDCMAX
								   FROM     SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
											INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section zusk ON MAMANU = SKMANU
																		  AND MAMASE = SKMASE
											INNER JOIN SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail zusf ON SKMANU = SFMANU
																		  AND SKMASE = SFMASE
																		  AND SKRKRS = SFRKRS
											INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco ON SFMANU = zuco.COMANU
																		  AND SFMASE = zuco.COMASE
																		  AND SFRKRS = CORKRS
																		  AND SFSDSQ = COSDSQ
																					--  AND zuco.COCTCO IN( 'PREM','INFO')
											INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 zum0 ON zuco.COMANU = zum0.M0MANU
																		  AND zuco.COMASE = zum0.M0MASE
																		  AND zuco.CORKRS = zum0.M0RKRS
																		  AND zuco.COSDSQ = zum0.M0SDSQ
											INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 zumy ON zum0.M0EDSG = zumy.MYEDSG
																		  AND MYEDDC IN (
																		  'PRMDTL',
																		  'PBVG1P',
																		  'PUED2P' )-- key 
								   WHERE    1 = 1
											AND zumy.MYENU1 <> 0.0
											AND zuma.MAMAPC NOT LIKE 'CEAR%'
								   GROUP BY MAPORF ,
											MAMANU + MAMASE ,
											SFMANU + SFMASE + SFRKRS + SFSDSQ ,
											MAMAPC
						-- CEAR ONLY
								   UNION ALL
								   SELECT   MAPORF COLLATE Latin1_General_CI_AI PolicyNumber ,
											MAMANU + MAMASE PolicyCode ,
											SFMANU + SFMASE + SFRKRS + SFSDSQ SectionDetailCode ,
											MAX(COCVPR) AS AWAC_PCT ,
											MAMAPC ,
											MAX(zuco.COCTCO) AS COCTCO ,
											MIN(zuco.COCTCO) AS COCTCOMIN ,
											MAX(zumy.MYEDDC) MYEDDC ,
											MIN(zumy.MYEDDC) MYEDDCMAX
								   FROM     SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
											INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section zusk ON MAMANU = SKMANU
																		  AND MAMASE = SKMASE
											INNER JOIN SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail zusf ON SKMANU = SFMANU
																		  AND SKMASE = SFMASE
																		  AND SKRKRS = SFRKRS
											INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco ON SFMANU = zuco.COMANU
																		  AND SFMASE = zuco.COMASE
																		  AND SFRKRS = CORKRS
																		  AND SFSDSQ = COSDSQ
																		  AND zuco.COCTCO IN (
																		  'INFO' )
											INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 zum0 ON zuco.COMANU = zum0.M0MANU
																		  AND zuco.COMASE = zum0.M0MASE
																		  AND zuco.CORKRS = zum0.M0RKRS
																		  AND zuco.COSDSQ = zum0.M0SDSQ
											INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 zumy ON zum0.M0EDSG = zumy.MYEDSG
																		  AND MYEDDC IN (
																		  'PRMDTL',
																		  'PBVG1P',
																		  'PUED2P' )-- key 
								   WHERE    1 = 1
											AND COCVPR <> 0.0
											AND zuma.MAMAPC LIKE 'CEAR%'
								   GROUP BY MAPORF ,
											MAMANU + MAMASE ,
											SFMANU + SFMASE + SFRKRS + SFSDSQ ,
											MAMAPC
			) temp_query
WHERE temp_query.SectionDetailCode IN (SELECT Section_Detail_Code FROM ##GeniusSections)

UPDATE gen SET Total_100_Prem_USD = CASE WHEN pct.AWAC_PCT = 100 THEN gen.Total_AWAC_Prem_USD ELSE 
					ROUND(gen.Total_AWAC_Prem_USD / (pct.AWAC_PCT / 100), 2) END,
		Total_100p_Prem = CASE WHEN pct.AWAC_PCT = 100 THEN gen.Total_AWAC_Prem_Orig ELSE ROUND(gen.Total_AWAC_Prem_Orig / (pct.AWAC_PCT / 100), 2) end
FROM ##GeniusSections AS gen
INNER JOIN ##tmp_awacPct AS pct
ON gen.Section_Detail_Code = pct.SectionDetailCode
WHERE Total_100_Prem_USD = 0 AND Total_AWAC_Prem_USD > 0
AND pct.AWAC_PCT > 0;

/*
--this update is wrong or ineffectual as it attempts to update a single SectionDetail record from multiple coverage records, with unpredictable results.
--there is another OriginalCurrency UPDATE further down this proc which works better
UPDATE   EDW_Staging.genius.SectionDetail
	SET OriginalCurrency = CoverageOrigCurrency
FROM  EDW_Staging.genius.SectionDetail  
		INNER JOIN ##Coverage_Current
			ON     ##Coverage_Current.SectionDetailCode = SectionDetail.SectionDetailCode 
*/                      


UPDATE   EDW_Staging.genius.SectionDetail
	SET AWAC_layer_ALAE = (CASE CoverageType WHEN 'ALAE flags' THEN cov_flg_1 ELSE NULL END)
		, UL_layer_ALAE =   (CASE CoverageType WHEN 'ALAE flags' THEN cov_flg_2 ELSE NULL END)
		, SIR_layer_ALAE =  (CASE CoverageType WHEN 'ALAE flags' THEN cov_flg_3 ELSE NULL END)
FROM  EDW_Staging.genius.SectionDetail
		INNER JOIN ##Coverage_Current
			ON ##Coverage_Current.SectionDetailCode = SectionDetail.SectionDetailCode 
WHERE  ##Coverage_Current.CoverageType = 'ALAE flags'


UPDATE   EDW_Staging.genius.SectionDetail
	SET Acct_Values_Orig = (CASE CoverageType WHEN 'Business Interruption' THEN LimitAmount ELSE '0' END)
		, Rate_Change  = (CASE CoverageType WHEN 'Business Interruption' THEN CONVERT(VARCHAR(200),COV_Nartve) ELSE NULL END)
FROM  EDW_Staging.genius.SectionDetail
		INNER JOIN ##Coverage_Current
			ON   ##Coverage_Current.SectionDetailCode = SectionDetail.SectionDetailCode  
WHERE   ##Coverage_Current.CoverageType = 'Business Interruption'



UPDATE   EDW_Staging.genius.SectionDetail
	SET BII_Limit= (CASE CoverageType WHEN 'BII' THEN LimitAmount ELSE '0' END)  
		, BII_Min = (CASE CoverageType WHEN 'BII' THEN Deductible1 ELSE '0' END)  
		, BII_Max = (CASE CoverageType WHEN 'BII' THEN Deductible2 ELSE '0' END)
		, BII_ExchangeRate = (CASE CoverageType WHEN 'BII' THEN ExchangeRate ELSE '0' END)  
FROM  EDW_Staging.genius.SectionDetail
		INNER JOIN ##Coverage_Current
			ON     ##Coverage_Current.SectionDetailCode = SectionDetail.SectionDetailCode  
 WHERE  ##Coverage_Current.CoverageType = 'BII'



UPDATE   EDW_Staging.genius.SectionDetail
	SET Buildings_Limit = (CASE CoverageType WHEN 'Buildings' THEN LimitAmount ELSE '0' END)  
		, Buildings_Min =(CASE CoverageType WHEN 'Buildings' THEN Deductible1 ELSE '0' END)  
		, Buildings_Max =(CASE CoverageType WHEN 'Buildings' THEN Deductible2 ELSE '0' END)
		, Buildings_ExchangeRate =(CASE CoverageType WHEN 'Buildings' THEN ExchangeRate ELSE '0' END)  
FROM  EDW_Staging.genius.SectionDetail
		INNER JOIN ##Coverage_Current
			ON  ##Coverage_Current.SectionDetailCode = SectionDetail.SectionDetailCode 
WHERE ##Coverage_Current.CoverageType = 'Buildings'


UPDATE   EDW_Staging.genius.SectionDetail
	SET CA_EQ_Acct_Values_Orig = (CASE CoverageType WHEN 'California Earthquake' THEN LimitAmount ELSE '0' END)
		, Reason_I_exposed_AWAC_capital = (CASE CoverageType WHEN 'California Earthquake' THEN CONVERT(VARCHAR(200),COV_Nartve) ELSE NULL END)
FROM  EDW_Staging.genius.SectionDetail
		INNER JOIN ##Coverage_Current
			ON     ##Coverage_Current.SectionDetailCode = SectionDetail.SectionDetailCode 
WHERE ##Coverage_Current.CoverageType = 'California Earthquake'



UPDATE   EDW_Staging.genius.SectionDetail
	SET Contents_Limit = (CASE CoverageType WHEN 'Contents' THEN LimitAmount ELSE '0' END)  
		, Contents_Min = (CASE CoverageType WHEN 'Contents' THEN Deductible1 ELSE '0' END)  
		, Contents_Max = (CASE CoverageType WHEN 'Contents' THEN Deductible2 ELSE '0' END)
		, Contents_ExchangeRate = (CASE CoverageType WHEN 'Contents' THEN ExchangeRate ELSE '0' END)
		, Loss_Record_5_year = (CASE CoverageType WHEN 'Contents' THEN CONVERT(VARCHAR(200),COV_Nartve) ELSE NULL END)
FROM  EDW_Staging.genius.SectionDetail
		INNER JOIN ##Coverage_Current
			ON    ##Coverage_Current.SectionDetailCode = SectionDetail.SectionDetailCode 
WHERE ##Coverage_Current.CoverageType = 'Contents'


UPDATE   EDW_Staging.genius.SectionDetail
	SET Pollution_Code = (CASE WHEN SectionDetail.productcode like 'CASG%' THEN (CASE CoverageType WHEN 'Extra Policy Data' THEN Cov_Poll_CD ELSE '-9999' END) ELSE '-9999'  END)
		--, Pollution_Code = (CASE SectionDetail.productcode WHEN 'CASG/Q' THEN (CASE CoverageType WHEN 'Extra Policy Data' THEN Cov_Poll_CD ELSE '-9999' END) ELSE '-9999'  END)
		, Industry_Class = (CASE CoverageType WHEN 'Extra Policy Data' THEN Cov_Industry_Class ELSE '-9999' END)
		, Type_of_Count =  (CASE SectionDetail.productcode WHEN 'CASH/Q' THEN (CASE CoverageType WHEN 'Extra Policy Data' THEN cov_flg_2 ELSE '-9999' END) ELSE '-9999'  END)
		, Eff_Rate_Chg =   (CASE CoverageType WHEN 'Extra Policy Data' THEN premiumrate ELSE '0' END)
		, Alt_Exp_US = (CASE CoverageType WHEN 'Extra Policy Data' THEN COV_EXT_NBR_1 ELSE '0' END)
		, Alt_Exp_ROW = (CASE CoverageType WHEN 'Extra Policy Data' THEN COV_EXT_NBR_2 ELSE '0' END)
		, Layer_Number = (CASE CoverageType WHEN 'Extra Policy Data' THEN COV_EXT_NBR_5 ELSE '0' END)
		, Alt_Exposure_base_units = (CASE CoverageType WHEN 'Extra Policy Data' THEN COV_EXT_CD_2 ELSE '-9999' END)
FROM  EDW_Staging.genius.SectionDetail
		INNER JOIN ##Coverage_Current
			ON   ##Coverage_Current.SectionDetailCode = SectionDetail.SectionDetailCode 
WHERE ##Coverage_Current.CoverageType = 'Extra Policy Data'



UPDATE   EDW_Staging.genius.SectionDetail
	SET FL_TX_Acct_Values_Orig =  CASE CoverageType WHEN 'Florida & Texas Wind' THEN LimitAmount ELSE '0' END
		, AAL = CASE CoverageType WHEN 'Florida & Texas Wind' THEN CONVERT(VARCHAR(200),COV_Nartve) ELSE NULL END
		, FL_TX_ExchangeRate = (CASE CoverageType WHEN 'Florida & Texas Wind' THEN ExchangeRate ELSE '0' END)
FROM  EDW_Staging.genius.SectionDetail
		INNER JOIN ##Coverage_Current
			ON     ##Coverage_Current.SectionDetailCode = SectionDetail.SectionDetailCode  
WHERE ##Coverage_Current.CoverageType = 'Florida & Texas Wind'



UPDATE   EDW_Staging.genius.SectionDetail
	SET Informational = (CASE CoverageType WHEN 'Informational' THEN LimitAmount ELSE '0' END)
		, Informational_ExchangeRate = (CASE CoverageType WHEN 'Informational' THEN ExchangeRate ELSE '0' END)
		, Reinstatement_Type  = CASE CoverageType WHEN 'Informational' THEN cov_flg_1 ELSE NULL END
		, Reinstatement_Number = CASE CoverageType WHEN 'Informational' THEN cov_flg_2 ELSE NULL END
FROM  EDW_Staging.genius.SectionDetail
		INNER JOIN ##Coverage_Current
ON     ##Coverage_Current.SectionDetailCode = SectionDetail.SectionDetailCode 
WHERE ##Coverage_Current.CoverageType = 'Informational'



UPDATE   EDW_Staging.genius.SectionDetail
	SET Occurrence_Attachment = (CASE CoverageType WHEN 'Occurrence' THEN Deductible2 ELSE '0' END)
		, Occurrence_PartOf = CASE CoverageType WHEN 'Occurrence' THEN Deductible1 ELSE '0' END
		, Occurrence_Limit = CASE CoverageType WHEN 'Occurrence' THEN LimitAmount ELSE '0' END
		, Occurrence_ExchangeRate = CASE CoverageType WHEN 'Occurrence' THEN ExchangeRate ELSE '0' END
		, Occurrence_Defense_InOut = CASE CoverageType WHEN 'Occurrence' THEN cov_flg_1 ELSE NULL END
		, OCC_Limits_per_Location_Project = CASE SectionDetail.productcode WHEN 'CASG/Q' THEN (CASE CoverageType WHEN 'Occurrence' THEN cov_flg_2 ELSE NULL END) ELSE NULL  END
		, Flood = CASE SectionDetail.productcode WHEN 'PROP/SB' THEN (CASE CoverageType WHEN 'Occurrence' THEN cov_flg_2 ELSE NULL END) ELSE NULL  END
		, DIC = CASE CoverageType WHEN 'Occurrence' THEN cov_flg_3 ELSE NULL END
		, Premium_100_PER = CASE CoverageType WHEN 'Occurrence' THEN Premium ELSE '0' END
		, MB = CASE CoverageType WHEN 'Occurrence' THEN COV_EXT_CD_1 ELSE NULL END
		, OCC_Retention = CASE SectionDetail.productcode WHEN 'CASP/Q' THEN (CASE CoverageType WHEN 'Occurrence' THEN COV_EXT_NBR_1 ELSE NULL END ) ELSE NULL  END
		, AWAC_PER = CASE SectionDetail.productcode WHEN 'PROP/SB' THEN (CASE CoverageType WHEN 'Occurrence' THEN COV_EXT_NBR_1 ELSE NULL END) ELSE NULL  END
		, EO_PER = CASE SectionDetail.productcode WHEN 'CASP/Q' THEN (CASE CoverageType WHEN 'Occurrence' THEN COV_EXT_NBR_2 ELSE NULL END) ELSE NULL  END
		, Non_pay_Cancel = CASE SectionDetail.productcode WHEN 'PROP/SB' THEN (CASE CoverageType WHEN 'Occurrence' THEN COV_EXT_NBR_2 ELSE NULL END) ELSE NULL  END
		, DO_PER = CASE CoverageType WHEN 'Occurrence' THEN COV_EXT_NBR_3 ELSE '0' END
		, Other_PER = CASE CoverageType WHEN 'Occurrence' THEN COV_EXT_NBR_4 ELSE '0' END
		, Occurrence_Layer_Number = CASE CoverageType WHEN 'Occurrence' THEN COV_EXT_NBR_5  ELSE '0' END
		, Occurrence_Descript_01 = CASE SectionDetail.productcode WHEN 'CASH/Q' THEN (CASE CoverageType WHEN 'Occurrence' THEN COV_EXT_REF_1 ELSE NULL END) ELSE NULL  END
		, Blended_Other_Description = CASE SectionDetail.productcode WHEN 'CASP/Q' THEN (CASE CoverageType WHEN 'Occurrence' THEN COV_EXT_REF_1 ELSE NULL END) ELSE NULL  END
		, Coverage = CASE SectionDetail.productcode WHEN 'PROP/SB' THEN (CASE CoverageType WHEN 'Occurrence' THEN COV_EXT_REF_1 ELSE NULL END) ELSE NULL  END
		, Occurrence_Descript_02 = CASE SectionDetail.productcode WHEN 'CASH/Q' THEN (CASE CoverageType WHEN 'Occurrence' THEN COV_EXT_REF_2 ELSE NULL END) ELSE NULL  END
		, Other_Coverage = CASE SectionDetail.productcode WHEN 'PROP/SB' THEN (CASE CoverageType WHEN 'Occurrence' THEN COV_EXT_REF_2 ELSE NULL END) ELSE NULL  END
FROM  EDW_Staging.genius.SectionDetail
		INNER JOIN ##Coverage_Current
			ON ##Coverage_Current.SectionDetailCode = SectionDetail.SectionDetailCode
WHERE  ##Coverage_Current.CoverageType = 'Occurrence'



UPDATE   EDW_Staging.genius.SectionDetail
	SET Deductible_Limit = (CASE CoverageType WHEN 'Deductible' THEN LimitAmount ELSE '0' END)  
		, Deductible_Min = (CASE CoverageType WHEN 'Deductible' THEN Deductible1 ELSE '0' END)  
		, Deductible_Max = (CASE CoverageType WHEN 'Deductible' THEN Deductible2 ELSE '0' END)
		, Deductible_ExchangeRate = (CASE CoverageType WHEN 'Deductible' THEN ExchangeRate ELSE '0' END)  
FROM  EDW_Staging.genius.SectionDetail
		INNER JOIN ##Coverage_Current
			ON ##Coverage_Current.SectionDetailCode = SectionDetail.SectionDetailCode  
WHERE ##Coverage_Current.CoverageType = 'Deductible'



UPDATE   EDW_Staging.genius.SectionDetail
	SET	Property_Damage_Acct_Values_Orig =  CASE CoverageType WHEN 'Property Damage' THEN LimitAmount ELSE '0' END
		, Average_Rates = CASE CoverageType WHEN 'Property Damage' THEN CONVERT(VARCHAR(200),COV_Nartve) ELSE NULL END
		, Property_Damage_ExchangeRate = (CASE CoverageType WHEN 'Property Damage' THEN ExchangeRate ELSE '0' END) 
FROM  EDW_Staging.genius.SectionDetail  
		INNER JOIN ##Coverage_Current
			ON ##Coverage_Current.SectionDetailCode = SectionDetail.SectionDetailCode  
WHERE ##Coverage_Current.CoverageType = 'Property Damage'


UPDATE   EDW_Staging.genius.SectionDetail
	SET Prem_Adjustment_Frequency = CASE CoverageType WHEN 'Premium' THEN cov_flg_1 ELSE NULL END
FROM  EDW_Staging.genius.SectionDetail
		INNER JOIN ##Coverage_Current
			ON  ##Coverage_Current.SectionDetailCode = SectionDetail.SectionDetailCode 
WHERE  ##Coverage_Current.CoverageType = 'Premium'
    


UPDATE   EDW_Staging.genius.SectionDetail
	SET Reinsurance_Limit = (CASE CoverageType WHEN 'Reinsurance' THEN LimitAmount  ELSE '0' END) 
		, Reinsurance_Deductible =  (CASE CoverageType WHEN 'Reinsurance' THEN Deductible1  ELSE '0' END)
		, Reinsurance_ExchangeRate =  (CASE CoverageType WHEN 'Reinsurance' THEN ExchangeRate  ELSE  '0'  END)
FROM  EDW_Staging.genius.SectionDetail
		INNER JOIN ##Coverage_Current
			ON ##Coverage_Current.SectionDetailCode = SectionDetail.SectionDetailCode 
WHERE ##Coverage_Current.CoverageType = 'Reinsurance'


UPDATE   EDW_Staging.genius.SectionDetail
	SET Non_Terrorism_Premium_100 = CASE CoverageType WHEN 'Terrorism' THEN LimitAmount ELSE '0' END
		, AWAC_non_Terrorism_Premium = CASE CoverageType WHEN 'Terrorism' THEN Deductible1 ELSE '0' END
		, Terr_Prem_100 = CASE CoverageType WHEN 'Terrorism' THEN Deductible2 ELSE '0' END
		, Terr_ExchangeRate = (CASE CoverageType WHEN 'Terrorism' THEN ExchangeRate ELSE '0' END)
		, AWAC_Terr_Prem = CASE CoverageType WHEN 'Terrorism' THEN Premium ELSE '0' END
FROM  EDW_Staging.genius.SectionDetail
		INNER JOIN ##Coverage_Current
			ON ##Coverage_Current.SectionDetailCode = SectionDetail.SectionDetailCode 
WHERE  ##Coverage_Current.CoverageType = 'Terrorism'


UPDATE   EDW_Staging.genius.SectionDetail
	SET TIV = (CASE CoverageType WHEN 'Total Ins Value (Info Only)' THEN LimitAmount ELSE '0' END)
		, TIV_ExchangeRate = (CASE CoverageType WHEN 'Total Ins Value (Info Only)' THEN ExchangeRate ELSE '0' END)
		-- , Account_Description = CASE CoverageType WHEN 'Total Ins Value (Info Only)' THEN CONVERT(VARCHAR(200),COV_Nartve) ELSE NULL END
FROM  EDW_Staging.genius.SectionDetail
		INNER JOIN ##Coverage_Current
			ON  ##Coverage_Current.SectionDetailCode = SectionDetail.SectionDetailCode 
WHERE  ##Coverage_Current.CoverageType = 'Total Ins Value (Info Only)'



UPDATE   EDW_Staging.genius.SectionDetail
	SET Total_AWAC_G_Lim = CASE CoverageType WHEN 'Total Sum Insured' THEN Deductible1 ELSE '0' END
		, Total_100_prem =   CASE CoverageType WHEN 'Total Sum Insured' THEN Deductible2 ELSE '0' END
		, Gross_Limit_USD =   CASE CoverageType WHEN 'Total Sum Insured' THEN 
    CASE WHEN LEN(COV_EXT_NBR_1) > 20 THEN SUBSTRING(COV_EXT_NBR_1, 1, 20) ELSE COV_EXT_NBR_1 END ELSE '0' END
		, Total_100_Prem_USD = CASE CoverageType WHEN 'Total Sum Insured' THEN COV_EXT_NBR_2 ELSE '0' END
		, Total_AWAC_Prem_Orig = CASE CoverageType WHEN 'Total Sum Insured' THEN COV_EXT_NBR_3 ELSE '0' END
		, Total_AWAC_Prem_USD = CASE CoverageType WHEN 'Total Sum Insured' THEN COV_EXT_NBR_4 ELSE '0' END
		, Total_No_of_layers = CASE CoverageType WHEN 'Total Sum Insured' THEN COV_EXT_NBR_5 ELSE '0' END
		, AWAC_Per_Total = CASE CoverageType WHEN 'Total Sum Insured' THEN COV_EXT_NBR_6 ELSE '0' END
FROM  EDW_Staging.genius.SectionDetail
		INNER JOIN ##Coverage_Current
			ON  ##Coverage_Current.SectionDetailCode = SectionDetail.SectionDetailCode 
WHERE ##Coverage_Current.CoverageType = 'Total Sum Insured'


-- Addition for CEAR product as it behaves differently in Genius to the above 
UPDATE   EDW_Staging.genius.SectionDetail
	SET Total_AWAC_G_Lim = CASE WHEN CoverageType='Premium' THEN  ##Coverage_Current.LimitAmount ELSE '0' END
		, Total_AWAC_Prem_Orig =CASE WHEN CoverageType='Premium' THEN  ##Coverage_Current.Premium ELSE '0' END
		, Total_AWAC_Prem_USD = CASE WHEN CoverageType='Premium' THEN  ##Coverage_Current.PremiumUSD ELSE '0' END
FROM  EDW_Staging.genius.SectionDetail
		INNER JOIN ##Coverage_Current
			ON  ##Coverage_Current.SectionDetailCode = SectionDetail.SectionDetailCode 
		JOIN EDW_Staging.genius.Policy Pol ON SectionDetail.PolicyCode=Pol.PolicyCode
WHERE ##Coverage_Current.CoverageType  IN ('Premium') AND Pol.ProductCode='CEAR';

UPDATE   EDW_Staging.genius.SectionDetail
	SET 
		 Total_100_prem =    CASE WHEN CoverageType='Informational' THEN  ##Coverage_Current.Premium ELSE '0' END,
		 Total_100_Prem_USD =    CASE WHEN CoverageType='Informational' THEN  ##Coverage_Current.PremiumUSD ELSE '0' END
FROM  EDW_Staging.genius.SectionDetail
		INNER JOIN ##Coverage_Current
			ON  ##Coverage_Current.SectionDetailCode = SectionDetail.SectionDetailCode 
		JOIN EDW_Staging.genius.Policy Pol ON SectionDetail.PolicyCode=Pol.PolicyCode
WHERE ##Coverage_Current.CoverageType  IN ('Informational') AND Pol.ProductCode='CEAR';




UPDATE   EDW_Staging.genius.SectionDetail
	SET ExtraExpense = (CASE CoverageType WHEN 'Extra Expense' THEN LimitAmount ELSE '0' END)
		, ExtraExpense_ExchangeRate = (CASE CoverageType WHEN 'Extra Expense' THEN ExchangeRate ELSE '0' END)  
FROM  EDW_Staging.genius.SectionDetail
		INNER JOIN ##Coverage_Current
			ON ##Coverage_Current.SectionDetailCode = SectionDetail.SectionDetailCode 
WHERE  ##Coverage_Current.CoverageType = 'Extra Expense'

-- START Original currency fix 
UPDATE  sd
SET     sd.OriginalCurrency = CASE WHEN curr.ORIG_CURR_CD IS NULL THEN '-9999' ELSE curr.ORIG_CURR_CD END
FROM    EDW_Staging.genius.SectionDetail sd
        LEFT OUTER JOIN ( SELECT DISTINCT
                                    MAPORF ,
                                    COOGCU ORIG_CURR_CD ,
                                    SFMANU + SFMASE + SFRKRS + SFSDSQ SectionDetailCode
                          FROM      SRC_GENIUS_DB.dbo.ZUMADF00_Master
                                    INNER JOIN SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail ON SFMANU = MAMANU
                                                              AND SFMASE = MAMASE
                                    INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage ON COMANU = SFMANU
                                                              AND COMASE = SFMASE
                                                              AND CORKRS = SFRKRS
                                                              AND COSDSQ = SFSDSQ
                          WHERE     1 = 1
                                    AND COCTCO IN ( 'occ' )
                          UNION ALL
                          SELECT DISTINCT
                                    MAPORF ,
                                    COOGCU ORIG_CURR_CD ,
                                    SFMANU + SFMASE + SFRKRS + SFSDSQ SectionDetailCode
                          FROM      SRC_GENIUS_DB.dbo.ZUMADF00_Master
                                    INNER JOIN SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail ON SFMANU = MAMANU
                                                              AND SFMASE = MAMASE
                                    INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage ON COMANU = SFMANU
                                                              AND COMASE = SFMASE
                                                              AND CORKRS = SFRKRS
                                                              AND COSDSQ = SFSDSQ
                          WHERE     1 = 1
                                    AND COCTCO IN ( 'agl' )
                                    AND MAPORF NOT IN (
                                    SELECT DISTINCT
                                            MAPORF
                                    FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master
                                            INNER JOIN SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail ON SFMANU = MAMANU
                                                              AND SFMASE = MAMASE
                                            INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage ON COMANU = SFMANU
                                                              AND COMASE = SFMASE
                                                              AND CORKRS = SFRKRS
                                                              AND COSDSQ = SFSDSQ
                                    WHERE   1 = 1
                                            AND COCTCO IN ( 'occ' ) )
                        ) curr ON curr.SectionDetailCode = sd.SectionDetailCode
WHERE   ISNULL(sd.OriginalCurrency, '-9999') = '-9999'
        --AND curr.ORIG_CURR_CD IS NOT NULL;

-- END Original currency fix 

/*
	SD-181230
*/
UPDATE   EDW_Staging.genius.SectionDetail
	SET Total_AWAC_G_Lim = gen.Total_AWAC_G_Lim
		, Total_100_prem =   gen.Total_100p_Prem
		, Gross_Limit_USD =   gen.Gross_Limit_USD
		, Total_100_Prem_USD = gen.Total_100_Prem_USD
		, Total_AWAC_Prem_Orig = gen.Total_AWAC_Prem_Orig
		, Total_AWAC_Prem_USD = gen.Total_AWAC_Prem_USD
		, OriginalCurrency = gen.OriginalCurrency
FROM  EDW_Staging.genius.SectionDetail AS sect
		INNER JOIN ##GeniusSections AS gen
			ON  sect.SectionDetailCode = gen.Section_Detail_Code;


DECLARE @SectionDetailCode VARCHAR(14)
DECLARE @LimitAmount  VARCHAR(20)
DECLARE @CoverageSeq  VARCHAR(5)
DECLARE @Deductible1  VARCHAR(20)
DECLARE @Deductible2  VARCHAR(20)
DECLARE @ExchangeRate VARCHAR(20)
DECLARE @cov_flg_1    VARCHAR(20)
DECLARE @cov_flg_2    VARCHAR(20)
DECLARE @COV_FLG_3    VARCHAR(20)
DECLARE @COV_EXT_NBR_1 VARCHAR(30)
DECLARE @COV_EXT_NBR_2 VARCHAR(30)
DECLARE @COV_EXT_NBR_3 VARCHAR(30)
DECLARE @COV_EXT_REF_1 VARCHAR(20)
DECLARE @COV_EXT_REF_2 VARCHAR(20)
DECLARE @productcode   VARCHAR(20)
DECLARE @COV_EXT_CD_1 VARCHAR(20)




DECLARE @SDLIST TABLE
(	SD_PK_ID INT IDENTITY(1,1) PRIMARY KEY
	, SectiondetailCode VARCHAR (100) 
)
	INSERT INTO @SDLIST (SectiondetailCode)
		Select SectiondetailCode 
				
		FROM EDW_Staging.genius.SectionDetail 
		
	
DECLARE @CurrentPK INT
DECLARE @MaxPK INT
SET @CurrentPK=1
SET @MaxPK =(SELECT MAX(SD_PK_ID) FROM @SDLIST)

WHILE @CurrentPK<=@MaxPK
	BEGIN
		--DECLARE  @SectionDetailCode VARCHAR(14)
		SET @SectionDetailCode = (SELECT SectiondetailCode FROM @SDLIST WHERE SD_PK_ID=@CurrentPK)
			
	
	
	

			--1 Aggregate Liability Update 

			DECLARE AGGList CURSOR 
			FOR 
				SELECT 	SectiondetailCode,
						CoverageSeq,
						LimitAmount,
						Deductible1,
						Deductible2,
						ExchangeRate,
						cov_flg_1,
						cov_flg_2,
						COV_EXT_NBR_1,
						COV_EXT_REF_1,
						COV_EXT_REF_2,
						ProductCode 
					FROM ##Coverage_Current
					WHERE CoverageType = 'Aggregate Liability' AND SectionDetailCode = @SectionDetailCode
					ORDER BY SectiondetailCode,CoverageSeq

			OPEN AGGList
			FETCH NEXT FROM AGGList INTO @SectionDetailCode,@CoverageSeq,@LimitAmount,@Deductible1,@Deductible2,@ExchangeRate,@cov_flg_1
											,@cov_flg_2,@COV_EXT_NBR_1,@COV_EXT_REF_1,@COV_EXT_REF_2,@productcode 
			IF (@@FETCH_STATUS = 0)
				BEGIN
					
					UPDATE   EDW_Staging.genius.SectionDetail
							SET Aggregate_Liability_Limit  = @LimitAmount
								, Aggregate_Liability_Attach = @Deductible2
								, Aggregate_Liability_PartOf = @Deductible1 
								, Aggregate_Liability_ExchangeRate = @ExchangeRate
								, Aggregate_Liability_Defense_InOut = (CASE @productcode WHEN 'CASG/Q' THEN @cov_flg_1 ELSE 'Uncoded' END)
								, Earthquake = (CASE @productcode WHEN 'PROP/SB' THEN @cov_flg_1 ELSE 'Uncoded' END)
								, AGG_Limits_per_Location_Project = @cov_flg_2
								, AGG_Retention =  @COV_EXT_NBR_1
								, Aggregate_Liability_Descript_01 = @COV_EXT_REF_1
								,Aggregare_Liability_Descript_02 =  @COV_EXT_REF_2
					--FROM  edw_staging.genius.SectionDetail
					WHERE     SectionDetailCode = @SectionDetailCode
					
					END

			CLOSE AGGList
			DEALLOCATE AGGList


-- 2 'Aggregate Sublimit' Update 

				DECLARE SUBLList CURSOR 
				FOR 
					SELECT 	SectiondetailCode,
							CoverageSeq,
							LimitAmount,
							Deductible1,
							Deductible2,
							ExchangeRate,
							cov_flg_1,
							cov_flg_2
					FROM ##Coverage_Current
					WHERE CoverageType = 'Aggregate Sublimit' AND SectionDetailCode = @SectionDetailCode
					ORDER BY SectiondetailCode,CoverageSeq


				OPEN SUBLList
				FETCH NEXT FROM SUBLList INTO @SectionDetailCode,@CoverageSeq,@LimitAmount,	@Deductible1,
												@Deductible2,@ExchangeRate,	@cov_flg_1,	@cov_flg_2

				IF (@@FETCH_STATUS = 0)
					BEGIN
				
						UPDATE   EDW_Staging.genius.SectionDetail
							SET Aggregate_Sublimit_Amount = @LimitAmount 
								, Aggregate_Sublimit_ExchangeRate = @ExchangeRate
								, Aggregate_Sublimit_Part_of = @Deductible1
								, Aggregate_Sublimit_Attachment = @Deductible2 
								, Aggregate_Sublimit_Defense_InOut = @cov_flg_1
								, AGG_SUB_Limits_per_Location_Project = @cov_flg_2 
						--FROM  edw_staging.genius.SectionDetail
						WHERE     SectionDetailCode = @SectionDetailCode
				
					END

				CLOSE SUBLList
				DEALLOCATE SUBLList

	-- 3 Retention Update 

				DECLARE RETNList CURSOR 
				FOR 
					SELECT 	SectiondetailCode,
							CoverageSeq,
							LimitAmount,
							Deductible1,
							ExchangeRate,
							cov_flg_1,
							cov_flg_2
					FROM ##Coverage_Current
					WHERE CoverageType = 'Retention' AND SectionDetailCode = @SectionDetailCode
					ORDER BY SectiondetailCode,CoverageSeq

				OPEN RETNList
				FETCH NEXT FROM RETNList INTO @SectionDetailCode,@CoverageSeq,@LimitAmount,	@Deductible1,
												@ExchangeRate,	@cov_flg_1,	@cov_flg_2

				IF (@@FETCH_STATUS = 0)
					BEGIN
				
						UPDATE   EDW_Staging.genius.SectionDetail
							SET Per_Occurrence_Retention = @LimitAmount 
								, Aggregate_Retention = @Deductible1
								, Retention_ExchangeRate = @ExchangeRate 
								, Retention_Defense_InOut = @cov_flg_1
								, RET_Limits_per_Location_Project = @cov_flg_2
						--FROM  edw_staging.genius.SectionDetail
						WHERE     SectionDetailCode = @SectionDetailCode
						
					END


				CLOSE RETNList
				DEALLOCATE RETNList

-- 4 Self-Insured Retention Update 

				DECLARE SIRList CURSOR 
				FOR 
					SELECT 	SectiondetailCode,
							CoverageSeq,
							LimitAmount,
							ExchangeRate,
							cov_flg_1,
							COV_EXT_REF_1,
							COV_EXT_REF_2
							FROM ##Coverage_Current
							WHERE CoverageType = 'Self-Insured Retention' AND SectionDetailCode = @SectionDetailCode
							ORDER BY SectiondetailCode,CoverageSeq

				OPEN SIRList
				FETCH NEXT FROM SIRList INTO @SectionDetailCode,@CoverageSeq,@LimitAmount,@ExchangeRate,
												@cov_flg_1,	@COV_EXT_REF_1,	@COV_EXT_REF_2


				IF (@@FETCH_STATUS = 0)
					BEGIN
				
						UPDATE   EDW_Staging.genius.SectionDetail
							SET SelfInsuredRetention_Limit = @LimitAmount
								, SIR_ExchangeRate = @ExchangeRate
								, SIR_Trigger  = @cov_flg_1
								, SIR_Descript_01 = @COV_EXT_REF_1
								, SIR_Descript_02 = @COV_EXT_REF_2 
						--FROM  edw_staging.genius.SectionDetail
						WHERE     SectionDetailCode = @SectionDetailCode
						
					END


				CLOSE SIRList
				DEALLOCATE SIRList

----  5 'Any Other Peril' Update

				DECLARE AOPList CURSOR 
				FOR 
					SELECT SectiondetailCode,
							CoverageSeq,
							LimitAmount,
							Deductible1,
							Deductible2,
							ExchangeRate,
							cov_flg_1,
							COV_FLG_2,
							COV_FLG_3,
							COV_EXT_CD_1,
							COV_EXT_NBR_1,
							COV_EXT_NBR_2,
							COV_EXT_NBR_3
							FROM ##Coverage_Current
							WHERE CoverageType = 'Any Other Peril' AND SectionDetailCode = @SectionDetailCode
							ORDER BY SectiondetailCode,CoverageSeq

				OPEN AOPList
				FETCH NEXT FROM AOPList INTO @SectionDetailCode,@CoverageSeq,@LimitAmount,@Deductible1,	@Deductible2,@ExchangeRate,@cov_flg_1,
												@COV_FLG_2,@COV_FLG_3,	@COV_EXT_CD_1,	@COV_EXT_NBR_1,	@COV_EXT_NBR_2,	@COV_EXT_NBR_3


				IF (@@FETCH_STATUS = 0)
					BEGIN
				
						UPDATE   EDW_Staging.genius.SectionDetail
							SET AOP_Sublimit = @LimitAmount
								, AOP_Aggregate_Limit = @Deductible1
								, AOP_Deductible = @Deductible2
								, AOP_Deduct_Type = @COV_FLG_1
								, AOP__ExchangeRate = @ExchangeRate
								, AOP_PD = @COV_FLG_2 
								, AOP_Zone = @COV_FLG_3 
								, AOP_BI = @COV_EXT_CD_1
								, AOP_PER_ded = @COV_EXT_NBR_1
								, AOP_Min_Deductible = @COV_EXT_NBR_2 
								, AOP_Max_Deductible =  @COV_EXT_NBR_3 
						--FROM  edw_staging.genius.SectionDetail
						WHERE     SectionDetailCode = @SectionDetailCode
					END

				CLOSE AOPList
				DEALLOCATE AOPList

----  6 'Quake' Update

				DECLARE QUAKList CURSOR 
				FOR 
					SELECT 	SectiondetailCode,
							CoverageSeq,
							LimitAmount,
							Deductible1,
							Deductible2,
							ExchangeRate,
							cov_flg_1,
							COV_FLG_2,
							COV_FLG_3,
							COV_EXT_CD_1,
							COV_EXT_NBR_1,
							COV_EXT_NBR_2,
							COV_EXT_NBR_3
					FROM ##Coverage_Current
					WHERE CoverageType = 'Quake' AND SectionDetailCode = @SectionDetailCode
					ORDER BY SectiondetailCode,CoverageSeq

				OPEN QUAKList
				FETCH NEXT FROM QUAKList INTO @SectionDetailCode,@CoverageSeq,@LimitAmount,	@Deductible1,@Deductible2,@ExchangeRate,@cov_flg_1,
												@COV_FLG_2,	@COV_FLG_3,	@COV_EXT_CD_1,@COV_EXT_NBR_1,@COV_EXT_NBR_2,@COV_EXT_NBR_3


				IF (@@FETCH_STATUS = 0)
					BEGIN
				
						UPDATE   EDW_Staging.genius.SectionDetail
						SET Quake_OCC_Limit= @LimitAmount 
							, Quake_Agg_Limit= @Deductible1  
							, Quake_deductible = @Deductible2  
							, Quake_ExchangeRate = @ExchangeRate 
							, Quake_PD = @cov_flg_2 
							, Quake_Zone = @cov_flg_3 
							, Quake_BI = @COV_EXT_CD_1 
							, Quake_PER_ded = @COV_EXT_NBR_1 
							, Quake_Min_Deductible = @COV_EXT_NBR_2 
							, Quake_Max_Deductible = @COV_EXT_NBR_3 
						--FROM  edw_staging.genius.SectionDetail
						WHERE     SectionDetailCode = @SectionDetailCode
						
					END


				CLOSE QUAKList
				DEALLOCATE QUAKList

				---- 7 'Flood' Update

				DECLARE FLODList CURSOR 
				FOR 
					SELECT 	SectiondetailCode,
							CoverageSeq,
							LimitAmount,
							Deductible1,
							Deductible2,
							ExchangeRate,
							cov_flg_1,
							COV_FLG_2,
							COV_FLG_3,
							COV_EXT_CD_1,
							COV_EXT_NBR_1,
							COV_EXT_NBR_2,
							COV_EXT_NBR_3
							FROM ##Coverage_Current
							WHERE CoverageType = 'Flood' AND SectionDetailCode = @SectionDetailCode
							ORDER BY SectiondetailCode,CoverageSeq

				OPEN FLODList
				FETCH NEXT FROM FLODList INTO @SectionDetailCode,@CoverageSeq,@LimitAmount,	@Deductible1,@Deductible2,@ExchangeRate,@cov_flg_1,	@COV_FLG_2,
												@COV_FLG_3,	@COV_EXT_CD_1,@COV_EXT_NBR_1,@COV_EXT_NBR_2,@COV_EXT_NBR_3


				IF (@@FETCH_STATUS = 0)
					BEGIN
				
						UPDATE   EDW_Staging.genius.SectionDetail
							SET Flood_Occ_Limit = @LimitAmount
								, Flood_Agg_Limit = @Deductible1 
								, Flood_Deductible = @Deductible2 
								, Flood_ExchangeRate = @ExchangeRate
								, Flood_PD = @cov_flg_2 
								, Flood_Zone = @cov_flg_3 
								, Flood_BI = @COV_EXT_CD_1 
								, Flood_PER_ded = @COV_EXT_NBR_1
								, Flood_Min_Deductible = @COV_EXT_NBR_2 
								, Flooe_Max_Deductible = @COV_EXT_NBR_3 
						--FROM  edw_staging.genius.SectionDetail
						WHERE     SectionDetailCode = @SectionDetailCode
				
					END


				CLOSE FLODList
				DEALLOCATE FLODList

				----  8  'Machinery Breakdown' Update

				DECLARE MBList CURSOR 
				FOR 
					SELECT	SectiondetailCode,
							CoverageSeq,
							LimitAmount,
							Deductible1,
							Deductible2,
							ExchangeRate,
							cov_flg_1,
							COV_FLG_2,
							COV_FLG_3,
							COV_EXT_CD_1,
							COV_EXT_NBR_1,
							COV_EXT_NBR_2,
							COV_EXT_NBR_3
							FROM ##Coverage_Current
							WHERE CoverageType = 'Machinery Breakdown' AND SectionDetailCode = @SectionDetailCode
							ORDER BY SectiondetailCode,CoverageSeq

				OPEN MBList
				FETCH NEXT FROM MBList INTO @SectionDetailCode,@CoverageSeq,@LimitAmount,@Deductible1,@Deductible2,	@ExchangeRate,@cov_flg_1,
											@COV_FLG_2,	@COV_FLG_3,	@COV_EXT_CD_1, @COV_EXT_NBR_1, 	@COV_EXT_NBR_2,	@COV_EXT_NBR_3


				IF (@@FETCH_STATUS = 0)
					BEGIN
				
						UPDATE   EDW_Staging.genius.SectionDetail
						SET Machinery_Breakdown_Sublimit = @LimitAmount 
							, Machinery_Breakdown_Aggregate_Limit = @Deductible1 
							, Machinery_Breakdown_Deductible = @Deductible2 
							, Machinery_Breakdown_Deduct_Type = @cov_flg_1 
							, Machinery_Breakdown_PD = @cov_flg_2 
							, Machinery_Breakdown_Zone = @cov_flg_3 
							, Machinery_Breakdown_BI = @COV_EXT_CD_1 
							, Machinery_Breakdown_PER_ded = @COV_EXT_NBR_1 
							, Machinery_Breakdown_Min_Deductible = @COV_EXT_NBR_2 
							, Machinery_Breakdown_Max_Deductible = @COV_EXT_NBR_3 
							, Machinery_Breakdown_ExchangeRate = @ExchangeRate 
						--FROM  edw_staging.genius.SectionDetail
						WHERE     SectionDetailCode = @SectionDetailCode
					END

				CLOSE MBList
				DEALLOCATE MBList


				----   9  'Wind' Update

				DECLARE WINDList CURSOR 
				FOR 
					SELECT SectiondetailCode,
							CoverageSeq,
							LimitAmount,
							Deductible1,
							Deductible2,
							ExchangeRate,
							cov_flg_1,
							COV_FLG_2,
							COV_FLG_3,
							COV_EXT_CD_1,
							COV_EXT_NBR_1,
							COV_EXT_NBR_2,
							COV_EXT_NBR_3
							FROM ##Coverage_Current
							WHERE CoverageType = 'Wind' AND SectionDetailCode = @SectionDetailCode
							ORDER BY SectiondetailCode,CoverageSeq

				OPEN WINDList
				FETCH NEXT FROM WINDList INTO @SectionDetailCode,@CoverageSeq,@LimitAmount,	@Deductible1,@Deductible2,	@ExchangeRate,
											@cov_flg_1,	@COV_FLG_2,	@COV_FLG_3,	@COV_EXT_CD_1,@COV_EXT_NBR_1,	@COV_EXT_NBR_2,	@COV_EXT_NBR_3


				IF (@@FETCH_STATUS = 0)
					BEGIN
				
						UPDATE   EDW_Staging.genius.SectionDetail
							SET Wind_Occ_Limit = @LimitAmount   
								, Wind_Agg_Limit = @Deductible1  
								, Wind_Deductible = @Deductible2 
								, Wind_ExchangeRate = @ExchangeRate 
								, Wind_PD = @cov_flg_2 
								, Wind_Zone = @cov_flg_3 
								, Wind_BI = @COV_EXT_CD_1 
								, Wind_Per_ded = @COV_EXT_NBR_1 
								, Wind_Min_Deductible = @COV_EXT_NBR_2 
								, Wind_Max_Deductible = @COV_EXT_NBR_3 
						--FROM  edw_staging.genius.SectionDetail
						WHERE     SectionDetailCode = @SectionDetailCode
					END


				CLOSE WINDList
				DEALLOCATE WINDList

	SET @CurrentPK=@CurrentPK+1
	CONTINUE
END

		/*Gather info for etl_controller*/
			
        SET @vn_last_processed_event_id = SCOPE_IDENTITY();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id);
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     ETL.dbo.day
                                       WHERE    today = 1
                                     );    

		/*Update etl_controller:*/
                       
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id;						
						
        --COMMIT TRANSACTION; 

    END TRY

  BEGIN CATCH
        
        --IF @@TRANCOUNT > 0
        --    BEGIN
        --        ROLLBACK TRANSACTION;
        --    END;

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

        SET @vs_user_message = 'Error: Loading table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.';

		/*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id;
            
		/*Log error in error_log table */

        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team';

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state );

    END CATCH;	
