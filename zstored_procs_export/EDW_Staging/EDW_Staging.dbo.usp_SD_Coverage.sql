-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_SD_Coverage


CREATE PROCEDURE [dbo].[usp_SD_Coverage]
AS 

  /*****************************************************************************
            **   Name:  [dbo].[usp_SD_Coverage]
            **   Desc:     updates table
            **   Tables:   EDW_Staging.dbo.STG_CBE_Coverage 
            **			EDW_Staging.dbo.STG_CBE_SectionDetail          
            **
            **    Date:			Author:             Description:
            **    ----------    ------------        ---------------------------------------
            **    9Jan2012    Suzanne Hirbour       Conversion from legacy .sql file
            **    16Aug2016   Tom Quinn				Update Original Currency Logic
            **
 ******************************************************************************/

    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
                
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
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

 IF NOT EXISTS (
                  SELECT etl_controller_key 
                  FROM   ETL.dbo.etl_controller
                  WHERE   process_name = @vs_process_name
                  )
                  
BEGIN
              
        SET @vs_user_message = 'Error: Initial logging failed '
            + @vs_process_name  + '.  Process was halted.'
                            
            /*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

            /*Raise error to SQL Agent*/
        
            
            SET @vn_error_severity = 1;
            SET @vn_error_state = 10 ;
			RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )
END

ELSE
      
      BEGIN


			BEGIN TRY 

					BEGIN TRANSACTION 
                                



TRUNCATE table EDW_Staging.dbo.MAP_Coverage_AltExposureBase
TRUNCATE TABLE EDW_Staging.dbo.STG_CBE_Coverage_Current


-- ===================  Insert records into Table
INSERT INTO EDW_Staging.dbo.MAP_Coverage_AltExposureBase
	(sectiondetailcode
	 ,coveragecode
	 , AltExpBase)
SELECT rtrim(sectiondetailcode) --as sectiondetailcode
		, rtrim(coveragecode) --as coveragecode 
		, rtrim(ZHAV_Code2.AVAVDS) --AS AltExpBase
FROM         EDW_Staging.dbo.STG_CBE_Coverage cov 
				INNER JOIN  src_genius_db.dbo.ZHAVDF00_Value ZHAV_Code2 
					ON cov.COV_EXT_CD_2 = ZHAV_Code2.AVAVCD
WHERE CoverageType = 'Extra Policy Data'
		AND (ZHAV_Code2.AVVLCD = 'AE')


-- ===================  Update Code
Update EDW_Staging.dbo.STG_CBE_Coverage 
	set COV_EXT_CD_2 = rtrim(ZHAV_Code2.AVAVDS)
FROM    EDW_Staging.dbo.STG_CBE_SectionDetail sd 
			INNER JOIN EDW_Staging.dbo.STG_CBE_Coverage cov 
				ON sd.SectionDetailCode = cov.SectionDetailCode 
			INNER JOIN  src_genius_db.dbo.ZHAVDF00_Value ZHAV_Code2 
				ON cov.COV_EXT_CD_2 = ZHAV_Code2.AVAVCD
WHERE     (cov.CoverageType = 'Extra Policy Data') 
			AND (NOT (ZHAV_Code2.AVAVDS IS NULL))
			AND (ZHAV_Code2.AVVLCD = 'AE')
			
			
-- ==== UPDATE ALT ExposureUnits ENDS ******************************

INSERT INTO [EDW_Staging].[dbo].[STG_CBE_Coverage_Current]
           ([PolicyCode]
           ,[SectionCode]
           ,[SectionDetailCode]
           ,[CoverageCode]
           ,[CoverageSeq]
           ,[CoverageEndorsementNumber]
           ,[CoverageName]
           ,[CoverageCategory]
           ,[CoverageType]
           ,[CoverageEndorsementStartDate]
           ,[CoverageEndorsementEndDate]
           ,[Kalido_TransactionDateTime]
           ,[CoverageOrigCurrency]
           ,[Deductible1Currency]
           ,[Deductible2Currency]
           ,[PremiumRate]
           ,[Premium]
           ,[PremiumUSD]
           ,[ExchangeRate]
           ,[RatingBasisAmount]
           ,[LimitAmount]
           ,[LimitAmountUSD]
           ,[Deductible1]
           ,[Deductible1USD]
           ,[Deductible2]
           ,[Deductible2USD]
           ,[COV_FLG_1]
           ,[COV_FLG_2]
           ,[COV_FLG_3]
           ,[COV_NBR_1]
           ,[COV_EXT_CD_1]
           ,[COV_EXT_CD_2]
           ,[COV_EXT_DT_1]
           ,[COV_EXT_DT_2]
           ,[COV_EXT_DT_3]
           ,[COV_EXT_DT_4]
           ,[COV_EXT_NBR_1]
           ,[COV_EXT_NBR_2]
           ,[COV_EXT_NBR_3]
           ,[COV_EXT_NBR_4]
           ,[COV_EXT_NBR_5]
           ,[COV_EXT_NBR_6]
           ,[COV_NARTVE]
           ,[COV_EXT_REF_1]
           ,[COV_EXT_REF_2]
           ,[ProductCode]
           ,[Cov_Poll_CD]
           ,[Cov_Industry_Class])
SELECT     STG_CBE_Coverage.PolicyCode, STG_CBE_Coverage.SectionCode, STG_CBE_Coverage.SectionDetailCode, STG_CBE_Coverage.CoverageCode,RIGHT(STG_CBE_Coverage.coverageCode,3) As CoverageSeq, 
                      STG_CBE_Coverage.CoverageEndorsementNumber, STG_CBE_Coverage.CoverageName, STG_CBE_Coverage.CoverageCategory, 
                      STG_CBE_Coverage.CoverageType, STG_CBE_Coverage.CoverageEndorsementStartDate, STG_CBE_Coverage.CoverageEndorsementEndDate, 
                      STG_CBE_Coverage.Kalido_TransactionDateTime, STG_CBE_Coverage.CoverageOrigCurrency, STG_CBE_Coverage.Deductible1Currency, 
                      STG_CBE_Coverage.Deductible2Currency, STG_CBE_Coverage.PremiumRate, STG_CBE_Coverage.Premium, STG_CBE_Coverage.PremiumUSD, 
                      STG_CBE_Coverage.ExchangeRate, STG_CBE_Coverage.RatingBasisAmount, STG_CBE_Coverage.LimitAmount, 
                      STG_CBE_Coverage.LimitAmountUSD, STG_CBE_Coverage.Deductible1, STG_CBE_Coverage.Deductible1USD, STG_CBE_Coverage.Deductible2, 
                      STG_CBE_Coverage.Deductible2USD, STG_CBE_Coverage.COV_FLG_1, STG_CBE_Coverage.COV_FLG_2, STG_CBE_Coverage.COV_FLG_3, 
                      STG_CBE_Coverage.COV_NBR_1, STG_CBE_Coverage.COV_EXT_CD_1, STG_CBE_Coverage.COV_EXT_CD_2, STG_CBE_Coverage.COV_EXT_DT_1, 
                      STG_CBE_Coverage.COV_EXT_DT_2, STG_CBE_Coverage.COV_EXT_DT_3, STG_CBE_Coverage.COV_EXT_DT_4, 
                      STG_CBE_Coverage.COV_EXT_NBR_1, STG_CBE_Coverage.COV_EXT_NBR_2, STG_CBE_Coverage.COV_EXT_NBR_3, 
                      STG_CBE_Coverage.COV_EXT_NBR_4, STG_CBE_Coverage.COV_EXT_NBR_5, STG_CBE_Coverage.COV_EXT_NBR_6, 
                      STG_CBE_Coverage.COV_NARTVE, STG_CBE_Coverage.COV_EXT_REF_1, STG_CBE_Coverage.COV_EXT_REF_2,STG_CBE_Coverage.COV_ProductCode As ProductCode,
						STG_CBE_Coverage.COV_POLL_CD As Cov_Poll_CD,STG_CBE_Coverage.COV_IND_CLASS As Cov_Industry_Class
FROM         EDW_Staging.dbo.STG_CBE_Coverage 
			Inner JOIN
					(SELECT CoverageCode, Max(CoverageEndorsementNumber)AS MaxCovEndorsNum
						FROM EDW_Staging.dbo.STG_CBE_Coverage
						GROUP BY CoverageCode
						)der_Max
							ON der_Max.CoverageCode=EDW_Staging.dbo.STG_CBE_Coverage.CoverageCode
								AND der_Max.MaxCovEndorsNum=EDW_Staging.dbo.STG_CBE_Coverage.CoverageEndorsementNumber
						
                   


UPDATE   EDW_Staging.dbo.STG_CBE_SectionDetail
	SET OriginalCurrency = CoverageOrigCurrency
FROM  EDW_Staging.dbo.STG_CBE_SectionDetail  
		INNER JOIN EDW_Staging.dbo.STG_CBE_Coverage_Current
			ON     STG_CBE_Coverage_Current.SectionDetailCode = STG_CBE_SectionDetail.SectionDetailCode 
                      


UPDATE   EDW_Staging.dbo.STG_CBE_SectionDetail
	SET AWAC_layer_ALAE = (CASE CoverageType WHEN 'ALAE flags' THEN cov_flg_1 ELSE NULL END)
		, UL_layer_ALAE =   (CASE CoverageType WHEN 'ALAE flags' THEN cov_flg_2 ELSE NULL END)
		, SIR_layer_ALAE =  (CASE CoverageType WHEN 'ALAE flags' THEN cov_flg_3 ELSE NULL END)
FROM  EDW_Staging.dbo.STG_CBE_SectionDetail
		INNER JOIN EDW_Staging.dbo.STG_CBE_Coverage_Current
			ON STG_CBE_Coverage_Current.SectionDetailCode = STG_CBE_SectionDetail.SectionDetailCode 
WHERE  STG_CBE_Coverage_Current.CoverageType = 'ALAE flags'


UPDATE   EDW_Staging.dbo.STG_CBE_SectionDetail
	SET Acct_Values_Orig = (CASE CoverageType WHEN 'Business Interruption' THEN LimitAmount ELSE '0' END)
		, Rate_Change  = (CASE CoverageType WHEN 'Business Interruption' THEN COV_NARTVE  ELSE NULL END)
FROM  EDW_Staging.dbo.STG_CBE_SectionDetail
		INNER JOIN EDW_Staging.dbo.STG_CBE_Coverage_Current
			ON   STG_CBE_Coverage_Current.SectionDetailCode = STG_CBE_SectionDetail.SectionDetailCode  
WHERE   STG_CBE_Coverage_Current.CoverageType = 'Business Interruption'



UPDATE   EDW_Staging.dbo.STG_CBE_SectionDetail
	SET BII_Limit= (CASE CoverageType WHEN 'BII' THEN LimitAmount ELSE '0' END)  
		, BII_Min = (CASE CoverageType WHEN 'BII' THEN Deductible1 ELSE '0' END)  
		, BII_Max = (CASE CoverageType WHEN 'BII' THEN Deductible2 ELSE '0' END)
		, BII_ExchangeRate = (CASE CoverageType WHEN 'BII' THEN ExchangeRate ELSE '0' END)  
FROM  EDW_Staging.dbo.STG_CBE_SectionDetail
		INNER JOIN EDW_Staging.dbo.STG_CBE_Coverage_Current
			ON     STG_CBE_Coverage_Current.SectionDetailCode = STG_CBE_SectionDetail.SectionDetailCode  
 WHERE  STG_CBE_Coverage_Current.CoverageType = 'BII'



UPDATE   EDW_Staging.dbo.STG_CBE_SectionDetail
	SET Buildings_Limit = (CASE CoverageType WHEN 'Buildings' THEN LimitAmount ELSE '0' END)  
		, Buildings_Min =(CASE CoverageType WHEN 'Buildings' THEN Deductible1 ELSE '0' END)  
		, Buildings_Max =(CASE CoverageType WHEN 'Buildings' THEN Deductible2 ELSE '0' END)
		, Buildings_ExchangeRate =(CASE CoverageType WHEN 'Buildings' THEN ExchangeRate ELSE '0' END)  
FROM  EDW_Staging.dbo.STG_CBE_SectionDetail
		INNER JOIN EDW_Staging.dbo.STG_CBE_Coverage_Current
			ON  STG_CBE_Coverage_Current.SectionDetailCode = STG_CBE_SectionDetail.SectionDetailCode 
WHERE STG_CBE_Coverage_Current.CoverageType = 'Buildings'


UPDATE   EDW_Staging.dbo.STG_CBE_SectionDetail
	SET CA_EQ_Acct_Values_Orig = (CASE CoverageType WHEN 'California Earthquake' THEN LimitAmount ELSE '0' END)
		, Reason_I_exposed_AWAC_capital = (CASE CoverageType WHEN 'California Earthquake' THEN CONVERT(VARCHAR(200),COV_Nartve) ELSE NULL END)
FROM  EDW_Staging.dbo.STG_CBE_SectionDetail
		INNER JOIN EDW_Staging.dbo.STG_CBE_Coverage_Current
			ON     STG_CBE_Coverage_Current.SectionDetailCode = STG_CBE_SectionDetail.SectionDetailCode 
WHERE STG_CBE_Coverage_Current.CoverageType = 'California Earthquake'



UPDATE   EDW_Staging.dbo.STG_CBE_SectionDetail
	SET Contents_Limit = (CASE CoverageType WHEN 'Contents' THEN LimitAmount ELSE '0' END)  
		, Contents_Min = (CASE CoverageType WHEN 'Contents' THEN Deductible1 ELSE '0' END)  
		, Contents_Max = (CASE CoverageType WHEN 'Contents' THEN Deductible2 ELSE '0' END)
		, Contents_ExchangeRate = (CASE CoverageType WHEN 'Contents' THEN ExchangeRate ELSE '0' END)
		, Loss_Record_5_year = (CASE CoverageType WHEN 'Contents' THEN COV_Nartve ELSE NULL END)
FROM  EDW_Staging.dbo.STG_CBE_SectionDetail
		INNER JOIN EDW_Staging.dbo.STG_CBE_Coverage_Current
			ON    STG_CBE_Coverage_Current.SectionDetailCode = STG_CBE_SectionDetail.SectionDetailCode 
WHERE STG_CBE_Coverage_Current.CoverageType = 'Contents'


UPDATE   EDW_Staging.dbo.STG_CBE_SectionDetail
	SET Pollution_Code = (CASE WHEN STG_CBE_SectionDetail.productcode like 'CASG%' THEN (CASE CoverageType WHEN 'Extra Policy Data' THEN Cov_Poll_CD ELSE '-9999' END) ELSE '-9999'  END)
		--, Pollution_Code = (CASE STG_CBE_SectionDetail.productcode WHEN 'CASG/Q' THEN (CASE CoverageType WHEN 'Extra Policy Data' THEN Cov_Poll_CD ELSE '-9999' END) ELSE '-9999'  END)
		, Industry_Class = (CASE CoverageType WHEN 'Extra Policy Data' THEN Cov_Industry_Class ELSE '-9999' END)
		, Type_of_Count =  (CASE STG_CBE_SectionDetail.productcode WHEN 'CASH/Q' THEN (CASE CoverageType WHEN 'Extra Policy Data' THEN cov_flg_2 ELSE '-9999' END) ELSE '-9999'  END)
		, Eff_Rate_Chg =   (CASE CoverageType WHEN 'Extra Policy Data' THEN premiumrate ELSE '0' END)
		, Alt_Exp_US = (CASE CoverageType WHEN 'Extra Policy Data' THEN COV_EXT_NBR_1 ELSE '0' END)
		, Alt_Exp_ROW = (CASE CoverageType WHEN 'Extra Policy Data' THEN COV_EXT_NBR_2 ELSE '0' END)
		, Layer_Number = (CASE CoverageType WHEN 'Extra Policy Data' THEN COV_EXT_NBR_5 ELSE '0' END)
		, Alt_Exposure_base_units = (CASE CoverageType WHEN 'Extra Policy Data' THEN COV_EXT_CD_2 ELSE '-9999' END)
FROM  EDW_Staging.dbo.STG_CBE_SectionDetail
		INNER JOIN EDW_Staging.dbo.STG_CBE_Coverage_Current
			ON   STG_CBE_Coverage_Current.SectionDetailCode = STG_CBE_SectionDetail.SectionDetailCode 
WHERE STG_CBE_Coverage_Current.CoverageType = 'Extra Policy Data'



UPDATE   EDW_Staging.dbo.STG_CBE_SectionDetail
	SET FL_TX_Acct_Values_Orig =  CASE CoverageType WHEN 'Florida & Texas Wind' THEN LimitAmount ELSE '0' END
		, AAL = CASE CoverageType WHEN 'Florida & Texas Wind' THEN Cov_Nartve ELSE NULL END
		, FL_TX_ExchangeRate = (CASE CoverageType WHEN 'Florida & Texas Wind' THEN ExchangeRate ELSE '0' END)
FROM  EDW_Staging.dbo.STG_CBE_SectionDetail
		INNER JOIN EDW_Staging.dbo.STG_CBE_Coverage_Current
			ON     STG_CBE_Coverage_Current.SectionDetailCode = STG_CBE_SectionDetail.SectionDetailCode  
WHERE STG_CBE_Coverage_Current.CoverageType = 'Florida & Texas Wind'



UPDATE   EDW_Staging.dbo.STG_CBE_SectionDetail
	SET Informational = (CASE CoverageType WHEN 'Informational' THEN LimitAmount ELSE '0' END)
		, Informational_ExchangeRate = (CASE CoverageType WHEN 'Informational' THEN ExchangeRate ELSE '0' END)
		, Reinstatement_Type  = CASE CoverageType WHEN 'Informational ' THEN cov_flg_1 ELSE NULL END
		, Reinstatement_Number = CASE CoverageType WHEN 'Informational ' THEN cov_flg_2 ELSE NULL END
FROM  EDW_Staging.dbo.STG_CBE_SectionDetail
		INNER JOIN EDW_Staging.dbo.STG_CBE_Coverage_Current
ON     STG_CBE_Coverage_Current.SectionDetailCode = STG_CBE_SectionDetail.SectionDetailCode 
WHERE STG_CBE_Coverage_Current.CoverageType = 'Informational'



UPDATE   EDW_Staging.dbo.STG_CBE_SectionDetail
	SET Occurrence_Attachment = (CASE CoverageType WHEN 'Occurrence' THEN Deductible2 ELSE '0' END)
		, Occurrence_PartOf = CASE CoverageType WHEN 'Occurrence' THEN Deductible1 ELSE '0' END
		, Occurrence_Limit = CASE CoverageType WHEN 'Occurrence' THEN LimitAmount ELSE '0' END
		, Occurrence_ExchangeRate = CASE CoverageType WHEN 'Occurrence' THEN ExchangeRate ELSE '0' END
		, Occurrence_Defense_InOut = CASE CoverageType WHEN 'Occurrence' THEN cov_flg_1 ELSE NULL END
		, OCC_Limits_per_Location_Project = CASE STG_CBE_SectionDetail.productcode WHEN 'CASG/Q' THEN (CASE CoverageType WHEN 'Occurrence' THEN cov_flg_2 ELSE NULL END) ELSE NULL  END
		, Flood = CASE STG_CBE_SectionDetail.productcode WHEN 'PROP/SB' THEN (CASE CoverageType WHEN 'Occurrence' THEN cov_flg_2 ELSE NULL END) ELSE NULL  END
		, DIC = CASE CoverageType WHEN 'Occurrence' THEN cov_flg_3 ELSE NULL END
		, Premium_100_PER = CASE CoverageType WHEN 'Occurrence' THEN Premium ELSE '0' END
		, MB = CASE CoverageType WHEN 'Occurrence' THEN COV_EXT_CD_1 ELSE NULL END
		, OCC_Retention = CASE STG_CBE_SectionDetail.productcode WHEN 'CASP/Q' THEN (CASE CoverageType WHEN 'Occurrence' THEN COV_EXT_NBR_1 ELSE NULL END ) ELSE NULL  END
		, AWAC_PER = CASE STG_CBE_SectionDetail.productcode WHEN 'PROP/SB' THEN (CASE CoverageType WHEN 'Occurrence' THEN COV_EXT_NBR_1 ELSE NULL END) ELSE NULL  END
		, EO_PER = CASE STG_CBE_SectionDetail.productcode WHEN 'CASP/Q' THEN (CASE CoverageType WHEN 'Occurrence' THEN COV_EXT_NBR_2 ELSE NULL END) ELSE NULL  END
		, Non_pay_Cancel = CASE STG_CBE_SectionDetail.productcode WHEN 'PROP/SB' THEN (CASE CoverageType WHEN 'Occurrence' THEN COV_EXT_NBR_2 ELSE NULL END) ELSE NULL  END
		, DO_PER = CASE CoverageType WHEN 'Occurrence' THEN COV_EXT_NBR_3 ELSE '0' END
		, Other_PER = CASE CoverageType WHEN 'Occurrence' THEN COV_EXT_NBR_4 ELSE '0' END
		, Occurrence_Layer_Number = CASE CoverageType WHEN 'Occurrence' THEN COV_EXT_NBR_5  ELSE '0' END
		, Occurrence_Descript_01 = CASE STG_CBE_SectionDetail.productcode WHEN 'CASH/Q' THEN (CASE CoverageType WHEN 'Occurrence' THEN COV_EXT_REF_1 ELSE NULL END) ELSE NULL  END
		, Blended_Other_Description = CASE STG_CBE_SectionDetail.productcode WHEN 'CASP/Q' THEN (CASE CoverageType WHEN 'Occurrence' THEN COV_EXT_REF_1 ELSE NULL END) ELSE NULL  END
		, Coverage = CASE STG_CBE_SectionDetail.productcode WHEN 'PROP/SB' THEN (CASE CoverageType WHEN 'Occurrence' THEN COV_EXT_REF_1 ELSE NULL END) ELSE NULL  END
		, Occurrence_Descript_02 = CASE STG_CBE_SectionDetail.productcode WHEN 'CASH/Q' THEN (CASE CoverageType WHEN 'Occurrence' THEN COV_EXT_REF_2 ELSE NULL END) ELSE NULL  END
		, Other_Coverage = CASE STG_CBE_SectionDetail.productcode WHEN 'PROP/SB' THEN (CASE CoverageType WHEN 'Occurrence' THEN COV_EXT_REF_2 ELSE NULL END) ELSE NULL  END
FROM  EDW_Staging.dbo.STG_CBE_SectionDetail
		INNER JOIN EDW_Staging.dbo.STG_CBE_Coverage_Current
			ON STG_CBE_Coverage_Current.SectionDetailCode = STG_CBE_SectionDetail.SectionDetailCode
WHERE  STG_CBE_Coverage_Current.CoverageType = 'Occurrence'



UPDATE   EDW_Staging.dbo.STG_CBE_SectionDetail
	SET Deductible_Limit = (CASE CoverageType WHEN 'Deductible' THEN LimitAmount ELSE '0' END)  
		, Deductible_Min = (CASE CoverageType WHEN 'Deductible' THEN Deductible1 ELSE '0' END)  
		, Deductible_Max = (CASE CoverageType WHEN 'Deductible' THEN Deductible2 ELSE '0' END)
		, Deductible_ExchangeRate = (CASE CoverageType WHEN 'Deductible' THEN ExchangeRate ELSE '0' END)  
FROM  EDW_Staging.dbo.STG_CBE_SectionDetail
		INNER JOIN EDW_Staging.dbo.STG_CBE_Coverage_Current
			ON STG_CBE_Coverage_Current.SectionDetailCode = STG_CBE_SectionDetail.SectionDetailCode  
WHERE STG_CBE_Coverage_Current.CoverageType = 'Deductible'



UPDATE   EDW_Staging.dbo.STG_CBE_SectionDetail
	SET	Property_Damage_Acct_Values_Orig =  CASE CoverageType WHEN 'Property Damage' THEN LimitAmount ELSE '0' END
		, Average_Rates = CASE CoverageType WHEN 'Property Damage' THEN cov_Nartve ELSE NULL END
		, Property_Damage_ExchangeRate = (CASE CoverageType WHEN 'Property Damage' THEN ExchangeRate ELSE '0' END) 
FROM  EDW_Staging.dbo.STG_CBE_SectionDetail  
		INNER JOIN EDW_Staging.dbo.STG_CBE_Coverage_Current
			ON STG_CBE_Coverage_Current.SectionDetailCode = STG_CBE_SectionDetail.SectionDetailCode  
WHERE STG_CBE_Coverage_Current.CoverageType = 'Property Damage'


UPDATE   EDW_Staging.dbo.STG_CBE_SectionDetail
	SET Prem_Adjustment_Frequency = CASE CoverageType WHEN 'Premium' THEN cov_flg_1 ELSE NULL END
FROM  EDW_Staging.dbo.STG_CBE_SectionDetail
		INNER JOIN EDW_Staging.dbo.STG_CBE_Coverage_Current
			ON  STG_CBE_Coverage_Current.SectionDetailCode = STG_CBE_SectionDetail.SectionDetailCode 
WHERE  STG_CBE_Coverage_Current.CoverageType = 'Premium'
    


UPDATE   EDW_Staging.dbo.STG_CBE_SectionDetail
	SET Reinsurance_Limit = (CASE CoverageType WHEN 'Reinsurance' THEN LimitAmount  ELSE '0' END) 
		, Reinsurance_Deductible =  (CASE CoverageType WHEN 'Reinsurance' THEN Deductible1  ELSE '0' END)
		, Reinsurance_ExchangeRate =  (CASE CoverageType WHEN 'Reinsurance' THEN ExchangeRate  ELSE  '0'  END)
FROM  EDW_Staging.dbo.STG_CBE_SectionDetail
		INNER JOIN EDW_Staging.dbo.STG_CBE_Coverage_Current
			ON STG_CBE_Coverage_Current.SectionDetailCode = STG_CBE_SectionDetail.SectionDetailCode 
WHERE STG_CBE_Coverage_Current.CoverageType = 'Reinsurance'


UPDATE   EDW_Staging.dbo.STG_CBE_SectionDetail
	SET Non_Terrorism_Premium_100 = CASE CoverageType WHEN 'Terrorism' THEN LimitAmount ELSE '0' END
		, AWAC_non_Terrorism_Premium = CASE CoverageType WHEN 'Terrorism' THEN Deductible1 ELSE '0' END
		, Terr_Prem_100 = CASE CoverageType WHEN 'Terrorism' THEN Deductible2 ELSE '0' END
		, Terr_ExchangeRate = (CASE CoverageType WHEN 'Terrorism' THEN ExchangeRate ELSE '0' END)
		, AWAC_Terr_Prem = CASE CoverageType WHEN 'Terrorism' THEN Premium ELSE '0' END
FROM  EDW_Staging.dbo.STG_CBE_SectionDetail
		INNER JOIN EDW_Staging.dbo.STG_CBE_Coverage_Current
			ON STG_CBE_Coverage_Current.SectionDetailCode = STG_CBE_SectionDetail.SectionDetailCode 
WHERE  STG_CBE_Coverage_Current.CoverageType = 'Terrorism'


UPDATE   EDW_Staging.dbo.STG_CBE_SectionDetail
	SET TIV = (CASE CoverageType WHEN 'Total Ins Value (Info Only)' THEN LimitAmount ELSE '0' END)
		, TIV_ExchangeRate = (CASE CoverageType WHEN 'Total Ins Value (Info Only)' THEN ExchangeRate ELSE '0' END)
		, Account_Description = CASE CoverageType WHEN 'Total Ins Value (Info Only)' THEN cov_Nartve ELSE NULL END
FROM  EDW_Staging.dbo.STG_CBE_SectionDetail
		INNER JOIN EDW_Staging.dbo.STG_CBE_Coverage_Current
			ON  STG_CBE_Coverage_Current.SectionDetailCode = STG_CBE_SectionDetail.SectionDetailCode 
WHERE  STG_CBE_Coverage_Current.CoverageType = 'Total Ins Value (Info Only)'



UPDATE   EDW_Staging.dbo.STG_CBE_SectionDetail
	SET Total_AWAC_G_Lim = CASE CoverageType WHEN 'Total Sum Insured' THEN Deductible1 ELSE '0' END
		, Total_100_prem =   CASE CoverageType WHEN 'Total Sum Insured' THEN Deductible2 ELSE '0' END
		, Gross_Limit_USD =   CASE CoverageType WHEN 'Total Sum Insured' THEN COV_EXT_NBR_1 ELSE '0' END
		, Total_100_Prem_USD = CASE CoverageType WHEN 'Total Sum Insured' THEN COV_EXT_NBR_2 ELSE '0' END
		, Total_AWAC_Prem_Orig = CASE CoverageType WHEN 'Total Sum Insured' THEN COV_EXT_NBR_3 ELSE '0' END
		, Total_AWAC_Prem_USD = CASE CoverageType WHEN 'Total Sum Insured' THEN COV_EXT_NBR_4 ELSE '0' END
		, Total_No_of_layers = CASE CoverageType WHEN 'Total Sum Insured' THEN COV_EXT_NBR_5 ELSE '0' END
		, AWAC_Per_Total = CASE CoverageType WHEN 'Total Sum Insured' THEN COV_EXT_NBR_6 ELSE '0' END
FROM  EDW_Staging.dbo.STG_CBE_SectionDetail
		INNER JOIN EDW_Staging.dbo.STG_CBE_Coverage_Current
			ON  STG_CBE_Coverage_Current.SectionDetailCode = STG_CBE_SectionDetail.SectionDetailCode 
WHERE STG_CBE_Coverage_Current.CoverageType = 'Total Sum Insured'


-- Addition for CEAR product as it behaves differently in Genius to the above 
UPDATE   EDW_Staging.dbo.STG_CBE_SectionDetail
	SET Total_AWAC_G_Lim = CASE WHEN CoverageType='Premium' THEN  STG_CBE_Coverage_Current.LimitAmount ELSE '0' END
		, Total_AWAC_Prem_Orig =CASE WHEN CoverageType='Premium' THEN  STG_CBE_Coverage_Current.Premium ELSE '0' END
		, Total_AWAC_Prem_USD = CASE WHEN CoverageType='Premium' THEN  STG_CBE_Coverage_Current.PremiumUSD ELSE '0' END
FROM  EDW_Staging.dbo.STG_CBE_SectionDetail
		INNER JOIN EDW_Staging.dbo.STG_CBE_Coverage_Current
			ON  STG_CBE_Coverage_Current.SectionDetailCode = STG_CBE_SectionDetail.SectionDetailCode 
		JOIN EDW_Staging.dbo.STG_CBE_Policy Pol ON STG_CBE_SectionDetail.PolicyCode=Pol.PolicyCode
WHERE STG_CBE_Coverage_Current.CoverageType  IN ('Premium') AND Pol.ProductCode='CEAR';

UPDATE   EDW_Staging.dbo.STG_CBE_SectionDetail
	SET 
		 Total_100_prem =    CASE WHEN CoverageType='Informational' THEN  STG_CBE_Coverage_Current.Premium ELSE '0' END,
		 Total_100_Prem_USD =    CASE WHEN CoverageType='Informational' THEN  STG_CBE_Coverage_Current.PremiumUSD ELSE '0' END
FROM  EDW_Staging.dbo.STG_CBE_SectionDetail
		INNER JOIN EDW_Staging.dbo.STG_CBE_Coverage_Current
			ON  STG_CBE_Coverage_Current.SectionDetailCode = STG_CBE_SectionDetail.SectionDetailCode 
		JOIN EDW_Staging.dbo.STG_CBE_Policy Pol ON STG_CBE_SectionDetail.PolicyCode=Pol.PolicyCode
WHERE STG_CBE_Coverage_Current.CoverageType  IN ('Informational') AND Pol.ProductCode='CEAR';




UPDATE   EDW_Staging.dbo.STG_CBE_SectionDetail
	SET ExtraExpense = (CASE CoverageType WHEN 'Extra Expense' THEN LimitAmount ELSE '0' END)
		, ExtraExpense_ExchangeRate = (CASE CoverageType WHEN 'Extra Expense' THEN ExchangeRate ELSE '0' END)  
FROM  EDW_Staging.dbo.STG_CBE_SectionDetail
		INNER JOIN EDW_Staging.dbo.STG_CBE_Coverage_Current
			ON STG_CBE_Coverage_Current.SectionDetailCode = STG_CBE_SectionDetail.SectionDetailCode 
WHERE  STG_CBE_Coverage_Current.CoverageType = 'Extra Expense'

-- START Original currency fix 
UPDATE  sd
SET     sd.OriginalCurrency = curr.ORIG_CURR_CD
FROM    EDW_Staging.dbo.STG_CBE_SectionDetail sd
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
WHERE   OriginalCurrency = '-9999'
        AND curr.ORIG_CURR_CD IS NOT NULL;

-- END Original currency fix 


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
				
		FROM EDW_Staging.dbo.STG_CBE_SectionDetail 
		
	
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
					FROM edw_staging.dbo.STG_CBE_Coverage_Current
					WHERE CoverageType = 'Aggregate Liability' AND SectionDetailCode = @SectionDetailCode
					ORDER BY SectiondetailCode,CoverageSeq

			OPEN AGGList
			FETCH NEXT FROM AGGList INTO @SectionDetailCode,@CoverageSeq,@LimitAmount,@Deductible1,@Deductible2,@ExchangeRate,@cov_flg_1
											,@cov_flg_2,@COV_EXT_NBR_1,@COV_EXT_REF_1,@COV_EXT_REF_2,@productcode 
			IF (@@FETCH_STATUS = 0)
				BEGIN
					
					UPDATE   EDW_Staging.dbo.STG_CBE_SectionDetail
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
					--FROM  edw_staging.dbo.STG_CBE_SectionDetail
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
					FROM edw_staging.dbo.STG_CBE_Coverage_Current
					WHERE CoverageType = 'Aggregate Sublimit' AND SectionDetailCode = @SectionDetailCode
					ORDER BY SectiondetailCode,CoverageSeq


				OPEN SUBLList
				FETCH NEXT FROM SUBLList INTO @SectionDetailCode,@CoverageSeq,@LimitAmount,	@Deductible1,
												@Deductible2,@ExchangeRate,	@cov_flg_1,	@cov_flg_2

				IF (@@FETCH_STATUS = 0)
					BEGIN
				
						UPDATE   EDW_Staging.dbo.STG_CBE_SectionDetail
							SET Aggregate_Sublimit_Amount = @LimitAmount 
								, Aggregate_Sublimit_ExchangeRate = @ExchangeRate
								, Aggregate_Sublimit_Part_of = @Deductible1
								, Aggregate_Sublimit_Attachment = @Deductible2 
								, Aggregate_Sublimit_Defense_InOut = @cov_flg_1
								, AGG_SUB_Limits_per_Location_Project = @cov_flg_2 
						--FROM  edw_staging.dbo.STG_CBE_SectionDetail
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
					FROM edw_staging.dbo.STG_CBE_Coverage_Current
					WHERE CoverageType = 'Retention' AND SectionDetailCode = @SectionDetailCode
					ORDER BY SectiondetailCode,CoverageSeq

				OPEN RETNList
				FETCH NEXT FROM RETNList INTO @SectionDetailCode,@CoverageSeq,@LimitAmount,	@Deductible1,
												@ExchangeRate,	@cov_flg_1,	@cov_flg_2

				IF (@@FETCH_STATUS = 0)
					BEGIN
				
						UPDATE   EDW_Staging.dbo.STG_CBE_SectionDetail
							SET Per_Occurrence_Retention = @LimitAmount 
								, Aggregate_Retention = @Deductible1
								, Retention_ExchangeRate = @ExchangeRate 
								, Retention_Defense_InOut = @cov_flg_1
								, RET_Limits_per_Location_Project = @cov_flg_2
						--FROM  edw_staging.dbo.STG_CBE_SectionDetail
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
							FROM edw_staging.dbo.STG_CBE_Coverage_Current
							WHERE CoverageType = 'Self-Insured Retention' AND SectionDetailCode = @SectionDetailCode
							ORDER BY SectiondetailCode,CoverageSeq

				OPEN SIRList
				FETCH NEXT FROM SIRList INTO @SectionDetailCode,@CoverageSeq,@LimitAmount,@ExchangeRate,
												@cov_flg_1,	@COV_EXT_REF_1,	@COV_EXT_REF_2


				IF (@@FETCH_STATUS = 0)
					BEGIN
				
						UPDATE   EDW_Staging.dbo.STG_CBE_SectionDetail
							SET SelfInsuredRetention_Limit = @LimitAmount
								, SIR_ExchangeRate = @ExchangeRate
								, SIR_Trigger  = @cov_flg_1
								, SIR_Descript_01 = @COV_EXT_REF_1
								, SIR_Descript_02 = @COV_EXT_REF_2 
						--FROM  edw_staging.dbo.STG_CBE_SectionDetail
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
							FROM edw_staging.dbo.STG_CBE_Coverage_Current
							WHERE CoverageType = 'Any Other Peril' AND SectionDetailCode = @SectionDetailCode
							ORDER BY SectiondetailCode,CoverageSeq

				OPEN AOPList
				FETCH NEXT FROM AOPList INTO @SectionDetailCode,@CoverageSeq,@LimitAmount,@Deductible1,	@Deductible2,@ExchangeRate,@cov_flg_1,
												@COV_FLG_2,@COV_FLG_3,	@COV_EXT_CD_1,	@COV_EXT_NBR_1,	@COV_EXT_NBR_2,	@COV_EXT_NBR_3


				IF (@@FETCH_STATUS = 0)
					BEGIN
				
						UPDATE   EDW_Staging.dbo.STG_CBE_SectionDetail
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
						--FROM  edw_staging.dbo.STG_CBE_SectionDetail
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
					FROM edw_staging.dbo.STG_CBE_Coverage_Current
					WHERE CoverageType = 'Quake' AND SectionDetailCode = @SectionDetailCode
					ORDER BY SectiondetailCode,CoverageSeq

				OPEN QUAKList
				FETCH NEXT FROM QUAKList INTO @SectionDetailCode,@CoverageSeq,@LimitAmount,	@Deductible1,@Deductible2,@ExchangeRate,@cov_flg_1,
												@COV_FLG_2,	@COV_FLG_3,	@COV_EXT_CD_1,@COV_EXT_NBR_1,@COV_EXT_NBR_2,@COV_EXT_NBR_3


				IF (@@FETCH_STATUS = 0)
					BEGIN
				
						UPDATE   EDW_Staging.dbo.STG_CBE_SectionDetail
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
						--FROM  edw_staging.dbo.STG_CBE_SectionDetail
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
							FROM edw_staging.dbo.STG_CBE_Coverage_Current
							WHERE CoverageType = 'Flood' AND SectionDetailCode = @SectionDetailCode
							ORDER BY SectiondetailCode,CoverageSeq

				OPEN FLODList
				FETCH NEXT FROM FLODList INTO @SectionDetailCode,@CoverageSeq,@LimitAmount,	@Deductible1,@Deductible2,@ExchangeRate,@cov_flg_1,	@COV_FLG_2,
												@COV_FLG_3,	@COV_EXT_CD_1,@COV_EXT_NBR_1,@COV_EXT_NBR_2,@COV_EXT_NBR_3


				IF (@@FETCH_STATUS = 0)
					BEGIN
				
						UPDATE   EDW_Staging.dbo.STG_CBE_SectionDetail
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
						--FROM  edw_staging.dbo.STG_CBE_SectionDetail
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
							FROM edw_staging.dbo.STG_CBE_Coverage_Current
							WHERE CoverageType = 'Machinery Breakdown' AND SectionDetailCode = @SectionDetailCode
							ORDER BY SectiondetailCode,CoverageSeq

				OPEN MBList
				FETCH NEXT FROM MBList INTO @SectionDetailCode,@CoverageSeq,@LimitAmount,@Deductible1,@Deductible2,	@ExchangeRate,@cov_flg_1,
											@COV_FLG_2,	@COV_FLG_3,	@COV_EXT_CD_1, @COV_EXT_NBR_1, 	@COV_EXT_NBR_2,	@COV_EXT_NBR_3


				IF (@@FETCH_STATUS = 0)
					BEGIN
				
						UPDATE   EDW_Staging.dbo.STG_CBE_SectionDetail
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
						--FROM  edw_staging.dbo.STG_CBE_SectionDetail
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
							FROM edw_staging.dbo.STG_CBE_Coverage_Current
							WHERE CoverageType = 'Wind' AND SectionDetailCode = @SectionDetailCode
							ORDER BY SectiondetailCode,CoverageSeq

				OPEN WINDList
				FETCH NEXT FROM WINDList INTO @SectionDetailCode,@CoverageSeq,@LimitAmount,	@Deductible1,@Deductible2,	@ExchangeRate,
											@cov_flg_1,	@COV_FLG_2,	@COV_FLG_3,	@COV_EXT_CD_1,@COV_EXT_NBR_1,	@COV_EXT_NBR_2,	@COV_EXT_NBR_3


				IF (@@FETCH_STATUS = 0)
					BEGIN
				
						UPDATE   EDW_Staging.dbo.STG_CBE_SectionDetail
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
						--FROM  edw_staging.dbo.STG_CBE_SectionDetail
						WHERE     SectionDetailCode = @SectionDetailCode
					END


				CLOSE WINDList
				DEALLOCATE WINDList

	SET @CurrentPK=@CurrentPK+1
	CONTINUE
END

SET @vn_rows_processed = ROWCOUNT_BIG()
					SET @vn_last_processed_event_id = SCOPE_IDENTITY()
					SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
					SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
													 @vn_max_event_id)
			                                         
					 SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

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
                ROLLBACK TRANSACTION ;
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

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

		END CATCH     

END





