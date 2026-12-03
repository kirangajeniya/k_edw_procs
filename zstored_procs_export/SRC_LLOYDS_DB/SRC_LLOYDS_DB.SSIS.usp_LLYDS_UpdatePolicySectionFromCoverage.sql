-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_LLYDS_UpdatePolicySectionFromCoverage






CREATE PROCEDURE [SSIS].[usp_LLYDS_UpdatePolicySectionFromCoverage]



AS

BEGIN

/**********************************************************************************************************
* SP Name:usp_LLYDS_UpdatePolicySectionFromCoverage
* Parameters: None
*			
*  
* Purpose:





*              
* 
*			
* Created By: rmotiani
* Created On: 07/24/2009
* Modified by:

*********************************************************************************************************/


SET NOCOUNT ON

DECLARE

@vsPrintMessage NVARCHAR(2000)=''

BEGIN TRY


/************************************************

For occurence and aggregate
*************************************************/

;WITH CTE_LimitsSectionAggOcc

AS


(



SELECT

lPolicySectionKey,
LimitAmount,
LimitAmountUSD,
ExposureAmount,
ExposureAmountUSD,
ExcessAmount,
ExcessAmountUSD,
Deductible,
DeductibleUSD,
bIsAggregateLimit,
ExchangeRate

FROM

(


SELECT
lPolicySectionKey				= lPolicySectionKey,
LimitAmount						= LimitAmount,
LimitAmountUSD					= LimitAmountUSD,
ExposureAmount					= ExposureAmount,
ExposureAmountUSD				= ExposureAmountUSD,
ExcessAmount					= ExcessAmount,
ExcessAmountUSD					= ExcessAmountUSD,
Deductible						= Deductible1,
DeductibleUSD					= Deductible1USD,
bExposureIncluded				= bExposureIncluded,
bIsAggregateLimit				= bIsAggregateLimit,
ExchangeRate					= ExchangeRate,
RowNum							= ROW_NUMBER() OVER (PARTITION BY lPolicySectionKey,bIsAggregateLimit ORDER BY bExposureIncluded)

FROM
EDW_STAGING.dbo.STG_CBE_Coverage_LLYDS
)v

WHERE RowNum=1

)

SELECT * INTO #LimitsSectionAggOcc FROM CTE_LimitsSectionAggOcc


UPDATE SD
SET 
Occurrence_Attachment = ExcessAmount,
Occurrence_PartOf = LimitAmount,
Occurrence_Limit = ExposureAmount,
Occurrence_ExchangeRate = ExchangeRate--,
FROM EDW_Staging.dbo.STG_CBE_SectionDetail_LLYDS SD
JOIN #LimitsSectionAggOcc COV
ON COV.lPolicySectionKey=SD. lPolicySectionKey   
WHERE bisAggregateLimit=0 





UPDATE   Edw_Staging.dbo.STG_CBE_SectionDetail_LLYDS
SET 
Aggregate_Liability_Limit  = ExposureAmount,
Aggregate_Liability_Attach = ExcessAmount,
Aggregate_Liability_PartOf = LimitAmount, 
Aggregate_Liability_ExchangeRate = ExchangeRate
FROM EDW_Staging.dbo.STG_CBE_SectionDetail_LLYDS SD
JOIN EDW_Staging.dbo.STG_CBE_Coverage_LLYDS COV
ON COV.lPolicySectionKey=SD. lPolicySectionKey   
WHERE bisAggregateLimit=1 

--UPDATE SD
--SET 
--AWAC_layer_ALAE = (CASE CoverageType WHEN 'ALAE flags' THEN cov_flg_1 ELSE NULL END),
--UL_layer_ALAE =   (CASE CoverageType WHEN 'ALAE flags' THEN cov_flg_2 ELSE NULL END),
--SIR_layer_ALAE =  (CASE CoverageType WHEN 'ALAE flags' THEN cov_flg_3 ELSE NULL END)
--FROM EDW_Staging.dbo.STG_CBE_SectionDetail_LLYDS SD
--JOIN EDW_Staging.dbo.STG_CBE_Coverage_LLYDS COV
--ON COV.lPolicySectionKey=SD. lPolicySectionKey   
--WHERE COV.CoverageType = 'ALAE flags'


UPDATE SD
SET 
Acct_Values_Orig = (CASE CoverageType WHEN 'Business Interruption' THEN ExposureAmount ELSE '0' END),
Rate_Change  = (CASE CoverageType WHEN 'Business Interruption' THEN COV_NARTVE  ELSE NULL END)
FROM EDW_Staging.dbo.STG_CBE_SectionDetail_LLYDS SD
JOIN EDW_Staging.dbo.STG_CBE_Coverage_LLYDS COV
ON COV.lPolicySectionKey=SD. lPolicySectionKey   
WHERE COV.CoverageType = 'Business Interruption'



UPDATE SD
SET 
BII_Limit= (CASE CoverageType WHEN 'BII' THEN ExposureAmount ELSE '0' END)  ,
BII_Min = (CASE CoverageType WHEN 'BII' THEN LimitAmount ELSE '0' END)  ,
BII_Max = (CASE CoverageType WHEN 'BII' THEN ExcessAmount ELSE '0' END),
BII_ExchangeRate = (CASE CoverageType WHEN 'BII' THEN ExchangeRate ELSE '0' END)  
FROM EDW_Staging.dbo.STG_CBE_SectionDetail_LLYDS SD
JOIN EDW_Staging.dbo.STG_CBE_Coverage_LLYDS COV
ON COV.lPolicySectionKey=SD. lPolicySectionKey   
WHERE COV.CoverageType = 'BII'


UPDATE SD
SET 
Buildings_Limit = (CASE CoverageType WHEN 'Buildings' THEN ExposureAmount ELSE '0' END)  ,
Buildings_Min =(CASE CoverageType WHEN 'Buildings' THEN LimitAmount ELSE '0' END)  ,
Buildings_Max =(CASE CoverageType WHEN 'Buildings' THEN ExcessAmount ELSE '0' END),
Buildings_ExchangeRate =(CASE CoverageType WHEN 'Buildings' THEN ExchangeRate ELSE '0' END)
FROM EDW_Staging.dbo.STG_CBE_SectionDetail_LLYDS SD
JOIN EDW_Staging.dbo.STG_CBE_Coverage_LLYDS COV
ON COV.lPolicySectionKey=SD. lPolicySectionKey   
WHERE COV.CoverageType = 'Buildings'
  

UPDATE SD
SET 
CA_EQ_Acct_Values_Orig = (CASE CoverageType WHEN 'California Earthquake' THEN ExposureAmount ELSE '0' END),
Reason_I_exposed_AWAC_capital = (CASE CoverageType WHEN 'California Earthquake' THEN COV_Nartve ELSE NULL END)
FROM EDW_Staging.dbo.STG_CBE_SectionDetail_LLYDS SD
JOIN EDW_Staging.dbo.STG_CBE_Coverage_LLYDS COV
ON COV.lPolicySectionKey=SD. lPolicySectionKey   
WHERE COV.CoverageType = 'California Earthquake'




UPDATE SD
SET 
Contents_Limit = (CASE CoverageType WHEN 'Contents' THEN ExposureAmount ELSE '0' END)  ,
Contents_Min = (CASE CoverageType WHEN 'Contents' THEN LimitAmount ELSE '0' END)  ,
Contents_Max = (CASE CoverageType WHEN 'Contents' THEN ExcessAmount ELSE '0' END),
Contents_ExchangeRate = (CASE CoverageType WHEN 'Contents' THEN ExchangeRate ELSE '0' END),
Loss_Record_5_year = (CASE CoverageType WHEN 'Contents' THEN COV_Nartve ELSE NULL END)
FROM EDW_Staging.dbo.STG_CBE_SectionDetail_LLYDS SD
JOIN EDW_Staging.dbo.STG_CBE_Coverage_LLYDS COV
ON COV.lPolicySectionKey=SD. lPolicySectionKey   
WHERE COV.CoverageType = 'Contents'


--UPDATE SD
--SET
--Pollution_Code = (CASE WHEN SD.productcode like 'CASG%' THEN (CASE CoverageType WHEN 'Extra Policy Data' THEN Cov_Poll_CD ELSE '-9999' END) ELSE '-9999'  END),
----Pollution_Code = (CASE STG_CBE_SectionDetail_LLYDS.productcode WHEN 'CASG/Q' THEN (CASE CoverageType WHEN 'Extra Policy Data' THEN Cov_Poll_CD ELSE '-9999' END) ELSE '-9999'  END),
----Industry_Class = (CASE CoverageType WHEN 'Extra Policy Data' THEN cov.Cov_Industry_Class ELSE '-9999' END),
--Type_of_Count =  (CASE SD.productcode WHEN 'CASH/Q' THEN (CASE CoverageType WHEN 'Extra Policy Data' THEN cov_flg_2 ELSE '-9999' END) ELSE '-9999'  END),
--Eff_Rate_Chg =   (CASE CoverageType WHEN 'Extra Policy Data' THEN premiumrate ELSE '0' END),
--Alt_Exp_US = (CASE CoverageType WHEN 'Extra Policy Data' THEN COV_EXT_NBR_1 ELSE '0' END),
--Alt_Exp_ROW = (CASE CoverageType WHEN 'Extra Policy Data' THEN COV_EXT_NBR_2 ELSE '0' END),
--Layer_Number = (CASE CoverageType WHEN 'Extra Policy Data' THEN COV_EXT_NBR_5 ELSE '0' END),
--Alt_Exposure_base_units = (CASE CoverageType WHEN 'Extra Policy Data' THEN COV_EXT_CD_2 ELSE '-9999' END)
--FROM EDW_Staging.dbo.STG_CBE_SectionDetail_LLYDS SD
--JOIN EDW_Staging.dbo.STG_CBE_Coverage_LLYDS COV
--ON COV.lPolicySectionKey=SD. lPolicySectionKey   
--WHERE COV.CoverageType = 'Extra Policy Data'

UPDATE SD
SET 
FL_TX_Acct_Values_Orig =  CASE CoverageType WHEN 'Florida & Texas Wind' THEN ExposureAmount ELSE '0' END,
AAL = CASE CoverageType WHEN 'Florida & Texas Wind' THEN Cov_Nartve ELSE NULL END,
FL_TX_ExchangeRate = (CASE CoverageType WHEN 'Florida & Texas Wind' THEN ExchangeRate ELSE '0' END)
FROM EDW_Staging.dbo.STG_CBE_SectionDetail_LLYDS SD
JOIN EDW_Staging.dbo.STG_CBE_Coverage_LLYDS COV
ON COV.lPolicySectionKey=SD. lPolicySectionKey   
WHERE COV.CoverageType = 'Florida & Texas Wind'


UPDATE SD
SET 
Informational = (CASE CoverageType WHEN 'Informational' THEN ExposureAmount ELSE '0' END),
Informational_ExchangeRate = (CASE CoverageType WHEN 'Informational' THEN ExchangeRate ELSE '0' END)--,
--Reinstatement_Type  = CASE CoverageType WHEN 'Informational ' THEN cov_flg_1 ELSE NULL END,
--Reinstatement_Number = CASE CoverageType WHEN 'Informational ' THEN cov_flg_2 ELSE NULL END
FROM EDW_Staging.dbo.STG_CBE_SectionDetail_LLYDS SD
JOIN EDW_Staging.dbo.STG_CBE_Coverage_LLYDS COV
ON COV.lPolicySectionKey=SD. lPolicySectionKey   
WHERE COV.CoverageType = 'Informational'





UPDATE SD
SET 
Deductible_Limit = (CASE CoverageType WHEN 'Deductible' THEN ExposureAmount ELSE '0' END)  ,
Deductible_Min = (CASE CoverageType WHEN 'Deductible' THEN LimitAmount ELSE '0' END)  ,
Deductible_Max = (CASE CoverageType WHEN 'Deductible' THEN ExcessAmount ELSE '0' END),
Deductible_ExchangeRate = (CASE CoverageType WHEN 'Deductible' THEN ExchangeRate ELSE '0' END)
FROM EDW_Staging.dbo.STG_CBE_SectionDetail_LLYDS SD
JOIN EDW_Staging.dbo.STG_CBE_Coverage_LLYDS COV
ON COV.lPolicySectionKey=SD. lPolicySectionKey   
WHERE COV.CoverageType = 'Deductible'






UPDATE SD
SET
Property_Damage_Acct_Values_Orig =  CASE CoverageType WHEN 'Property Damage' THEN ExposureAmount ELSE '0' END,
Average_Rates = CASE CoverageType WHEN 'Property Damage' THEN cov_Nartve ELSE NULL END,
Property_Damage_ExchangeRate = (CASE CoverageType WHEN 'Property Damage' THEN ExchangeRate ELSE '0' END) 
FROM EDW_Staging.dbo.STG_CBE_SectionDetail_LLYDS SD
JOIN EDW_Staging.dbo.STG_CBE_Coverage_LLYDS COV
ON COV.lPolicySectionKey=SD. lPolicySectionKey   
WHERE COV.CoverageType = 'Property Damage'


--UPDATE SD
--SET
--Prem_Adjustment_Frequency = CASE CoverageType WHEN 'Premium' THEN cov_flg_1 ELSE NULL END
--FROM EDW_Staging.dbo.STG_CBE_SectionDetail_LLYDS SD
--JOIN EDW_Staging.dbo.STG_CBE_Coverage_LLYDS COV
--ON COV.lPolicySectionKey=SD. lPolicySectionKey   
--WHERE COV.CoverageType = 'Premium'



    


UPDATE SD
SET 
Reinsurance_Limit = (CASE CoverageType WHEN 'Reinsurance' THEN ExposureAmount  ELSE '0' END) ,
Reinsurance_Deductible =  (CASE CoverageType WHEN 'Reinsurance' THEN LimitAmount  ELSE '0' END), 
Reinsurance_ExchangeRate =  (CASE CoverageType WHEN 'Reinsurance' THEN ExchangeRate  ELSE  '0'  END)
FROM EDW_Staging.dbo.STG_CBE_SectionDetail_LLYDS SD
JOIN EDW_Staging.dbo.STG_CBE_Coverage_LLYDS COV
ON COV.lPolicySectionKey=SD. lPolicySectionKey   
WHERE COV.CoverageType = 'Reinsurance'


UPDATE SD
SET
Non_Terrorism_Premium_100 = CASE CoverageType WHEN 'Terrorism' THEN ExposureAmount ELSE '0' END,
AWAC_non_Terrorism_Premium = CASE CoverageType WHEN 'Terrorism' THEN LimitAmount ELSE '0' END,
Terr_Prem_100 = CASE CoverageType WHEN 'Terrorism' THEN ExcessAmount ELSE '0' END,
Terr_ExchangeRate = (CASE CoverageType WHEN 'Terrorism' THEN ExchangeRate ELSE '0' END),
AWAC_Terr_Prem = CASE CoverageType WHEN 'Terrorism' THEN Premium ELSE '0' END
FROM EDW_Staging.dbo.STG_CBE_SectionDetail_LLYDS SD
JOIN EDW_Staging.dbo.STG_CBE_Coverage_LLYDS COV
ON COV.lPolicySectionKey=SD. lPolicySectionKey   
WHERE COV.CoverageType = 'Terrorism'




UPDATE SD
SET 
TIV = (CASE CoverageType WHEN 'Total Ins Value (Info Only)' THEN ExposureAmount ELSE '0' END),
TIV_ExchangeRate = (CASE CoverageType WHEN 'Total Ins Value (Info Only)' THEN ExchangeRate ELSE '0' END),
Account_Description = CASE CoverageType WHEN 'Total Ins Value (Info Only)' THEN cov_Nartve ELSE NULL END
FROM EDW_Staging.dbo.STG_CBE_SectionDetail_LLYDS SD
JOIN EDW_Staging.dbo.STG_CBE_Coverage_LLYDS COV
ON COV.lPolicySectionKey=SD. lPolicySectionKey   
WHERE COV.CoverageType = 'Total Ins Value (Info Only)'




UPDATE SD
SET
Total_AWAC_G_Lim = CASE CoverageType WHEN 'Total Sum Insured' THEN LimitAmount ELSE '0' END,
Total_100_prem =   CASE CoverageType WHEN 'Total Sum Insured' THEN ExcessAmount ELSE '0' END,
Gross_Limit_USD =   CASE CoverageType WHEN 'Total Sum Insured' THEN COV_EXT_NBR_1 ELSE '0' END,
Total_100_Prem_USD = CASE CoverageType WHEN 'Total Sum Insured' THEN COV_EXT_NBR_2 ELSE '0' END,
Total_AWAC_Prem_Orig = CASE CoverageType WHEN 'Total Sum Insured' THEN COV_EXT_NBR_3 ELSE '0' END,
Total_AWAC_Prem_USD = CASE CoverageType WHEN 'Total Sum Insured' THEN COV_EXT_NBR_4 ELSE '0' END,
Total_No_of_layers = CASE CoverageType WHEN 'Total Sum Insured' THEN COV_EXT_NBR_5 ELSE '0' END,
AWAC_Per_Total = CASE CoverageType WHEN 'Total Sum Insured' THEN COV_EXT_NBR_6 ELSE '0' END
FROM EDW_Staging.dbo.STG_CBE_SectionDetail_LLYDS SD
JOIN EDW_Staging.dbo.STG_CBE_Coverage_LLYDS COV
ON COV.lPolicySectionKey=SD. lPolicySectionKey   
WHERE COV.CoverageType = 'Total Sum Insured'






UPDATE SD
SET 
ExtraExpense = (CASE CoverageType WHEN 'Extra Expense' THEN ExposureAmount ELSE '0' END),
ExtraExpense_ExchangeRate = (CASE CoverageType WHEN 'Extra Expense' THEN ExchangeRate ELSE '0' END) 
FROM EDW_Staging.dbo.STG_CBE_SectionDetail_LLYDS SD
JOIN EDW_Staging.dbo.STG_CBE_Coverage_LLYDS COV
ON COV.lPolicySectionKey=SD. lPolicySectionKey   
WHERE COV.CoverageType = 'Extra Expense'
 


--PRINT 'Coveragecurrent Table is Ready...'
--PRINT 'Cursor Job Begins'

--DECLARE @lPolicySectionKey INT
--DECLARE @ExposureAmount  VARCHAR(20)
--DECLARE @CoverageSeq  VARCHAR(5)
--DECLARE @LimitAmount  VARCHAR(20)
--DECLARE @ExcessAmount  VARCHAR(20)
--DECLARE @ExchangeRate VARCHAR(20)
--DECLARE @cov_flg_1    VARCHAR(20)
--DECLARE @cov_flg_2    VARCHAR(20)
--DECLARE @COV_FLG_3    VARCHAR(20)
--DECLARE @COV_EXT_NBR_1 VARCHAR(30)
--DECLARE @COV_EXT_NBR_2 VARCHAR(30)
--DECLARE @COV_EXT_NBR_3 VARCHAR(30)
--DECLARE @COV_EXT_REF_1 VARCHAR(20)
--DECLARE @COV_EXT_REF_2 VARCHAR(20)
--DECLARE @productcode   VARCHAR(20)
--DECLARE @COV_EXT_CD_1 VARCHAR(20)

--DECLARE SDList CURSOR FOR Select Distinct lPolicySectionKey FROM Edw_Staging.dbo.STG_CBE_Coverage_LLYDS -----WHERE SectionDetailCode =  '51722800103001' --- '51694900103001' ---'51717800101001' --- '51694100101001' -- '51698700101001' ---'00109700101001'

--OPEN SDList
--FETCH NEXT FROM SDList INTO @lPolicySectionKey

--WHILE @@FETCH_STATUS = 0
--BEGIN    ---- Outer While
----Print 'SD' + @SectionDetailCode

--1 Aggregate Liability Update 

--DECLARE AGGList CURSOR FOR SELECT 
--lPolicySectionKey,
--1 AS CoverageSeq,
--ExposureAmount,
--LimitAmount,
--ExcessAmount,
--ExchangeRate,
--cov_flg_1,
--cov_flg_2,
--COV_EXT_NBR_1,
--COV_EXT_REF_1,
--COV_EXT_REF_2,
--COV_ProductCode 
--FROM Edw_Staging.dbo.STG_CBE_Coverage_LLYDS
--WHERE CoverageType = 'Aggregate Liability' AND lPolicySectionKey = @lPolicySectionKey
--ORDER BY lPolicySectionKey

--OPEN AGGList
--FETCH NEXT FROM AGGList INTO @lPolicySectionKey,@CoverageSeq,@ExposureAmount,
--@LimitAmount,
--@ExcessAmount,
--@ExchangeRate,
--@cov_flg_1,
--@cov_flg_2,
--@COV_EXT_NBR_1,
--@COV_EXT_REF_1,
--@COV_EXT_REF_2,
--@productcode 
--IF (@@FETCH_STATUS = 0)
--BEGIN
--PRINT 'SD:' + CONVERT(VARCHAR,@lPolicySectionKey) + 'CovSeq:' + @CoverageSeq + 'LimAmt:' + @ExposureAmount + 'Ded1:'+ @LimitAmount
--UPDATE   Edw_Staging.dbo.STG_CBE_SectionDetail_LLYDS
--SET 
--Aggregate_Liability_Limit  = @ExposureAmount, 
--Aggregate_Liability_Attach = @ExcessAmount,
--Aggregate_Liability_PartOf = @LimitAmount, 
--Aggregate_Liability_ExchangeRate = @ExchangeRate,
--Aggregate_Liability_Defense_InOut = (CASE @productcode WHEN 'CASG/Q' THEN @cov_flg_1 ELSE 'Uncoded' END),
--Earthquake = (CASE @productcode WHEN 'PROP/SB' THEN @cov_flg_1 ELSE 'Uncoded' END),
--AGG_Limits_per_Location_Project = @cov_flg_2, 
--AGG_Retention =  @COV_EXT_NBR_1,
--Aggregate_Liability_Descript_01 = @COV_EXT_REF_1,
--Aggregare_Liability_Descript_02 =  @COV_EXT_REF_2
--FROM  Edw_Staging.dbo.STG_CBE_SectionDetail_LLYDS
--WHERE     lPolicySectionKey = @lPolicySectionKey
--END


--select Aggregate_Liability_Limit FROM  Edw_Staging.dbo.STG_CBE_SectionDetail_LLYDS


--CLOSE AGGList
--DEALLOCATE AGGList


-- 2 'Aggregate Sublimit' Update 

--DECLARE SUBLList CURSOR FOR SELECT 
--lPolicySectionKey,
--1 AS CoverageSeq,
--ExposureAmount,
--LimitAmount,
--ExcessAmount,
--ExchangeRate,
--cov_flg_1,
--cov_flg_2
--FROM Edw_Staging.dbo.STG_CBE_Coverage_LLYDS
--WHERE CoverageType = 'Aggregate Sublimit' AND lPolicySectionKey = @lPolicySectionKey
--ORDER BY lPolicySectionKey


--OPEN SUBLList
--FETCH NEXT FROM SUBLList INTO @lPolicySectionKey,@CoverageSeq,@ExposureAmount,
--@LimitAmount,
--@ExcessAmount,
--@ExchangeRate,
--@cov_flg_1,
--@cov_flg_2

--IF (@@FETCH_STATUS = 0)
--BEGIN
--PRINT 'SD:' + CONVERT(VARCHAR,@lPolicySectionKey)+ 'CovSeq:' + @CoverageSeq + 'LimAmt:' + @ExposureAmount + 'Ded1:'+ @LimitAmount
--UPDATE   Edw_Staging.dbo.STG_CBE_SectionDetail_LLYDS
--SET 
--Aggregate_Sublimit_Amount = @ExposureAmount, 
--Aggregate_Sublimit_ExchangeRate = @ExchangeRate, 
--Aggregate_Sublimit_Part_of = @LimitAmount, 
--Aggregate_Sublimit_Attachment = @ExcessAmount, 
--Aggregate_Sublimit_Defense_InOut = @cov_flg_1,
--AGG_SUB_Limits_per_Location_Project = @cov_flg_2 
--FROM  Edw_Staging.dbo.STG_CBE_SectionDetail_LLYDS
--WHERE     lPolicySectionKey = @lPolicySectionKey
--END

--CLOSE SUBLList
--DEALLOCATE SUBLList

---- 3 Retention Update 

--DECLARE RETNList CURSOR FOR SELECT 
--lPolicySectionKey,
--1 AS CoverageSeq,
--ExposureAmount,
--LimitAmount,
--ExchangeRate,
--cov_flg_1,
--cov_flg_2
--FROM Edw_Staging.dbo.STG_CBE_Coverage_LLYDS
--WHERE CoverageType = 'Retention' AND lPolicySectionKey = @lPolicySectionKey
--ORDER BY lPolicySectionKey

--OPEN RETNList
--FETCH NEXT FROM RETNList INTO @lPolicySectionKey,@CoverageSeq,@ExposureAmount,
--@LimitAmount,
--@ExchangeRate,
--@cov_flg_1,
--@cov_flg_2

--IF (@@FETCH_STATUS = 0)
--BEGIN
--PRINT 'RETN '+ 'SD:' + CONVERT(VARCHAR,@lPolicySectionKey) + 'CovSeq:' + @CoverageSeq + 'LimAmt:' + @ExposureAmount + 'Ded1:'+ @LimitAmount
--UPDATE   Edw_Staging.dbo.STG_CBE_SectionDetail_LLYDS
--SET 
--Per_Occurrence_Retention = @ExposureAmount, 
--Aggregate_Retention = @LimitAmount,
--Retention_ExchangeRate = @ExchangeRate, 
--Retention_Defense_InOut = @cov_flg_1, 
--RET_Limits_per_Location_Project = @cov_flg_2
--FROM  Edw_Staging.dbo.STG_CBE_SectionDetail_LLYDS
--WHERE     lPolicySectionKey = @lPolicySectionKey
--END


--CLOSE RETNList
--DEALLOCATE RETNList

---- 4 Self-Insured Retention Update 

--DECLARE SIRList CURSOR FOR SELECT 
--lPolicySectionKey,
--1 AS CoverageSeq,
--ExposureAmount,
--ExchangeRate,
--cov_flg_1,
--COV_EXT_REF_1,
--COV_EXT_REF_2
--FROM Edw_Staging.dbo.STG_CBE_Coverage_LLYDS
--WHERE CoverageType = 'Self-Insured Retention' AND lPolicySectionKey = @lPolicySectionKey
--ORDER BY lPolicySectionKey

--OPEN SIRList
--FETCH NEXT FROM SIRList INTO @lPolicySectionKey,@CoverageSeq,@ExposureAmount,
--@ExchangeRate,
--@cov_flg_1,
--@COV_EXT_REF_1,
--@COV_EXT_REF_2


--IF (@@FETCH_STATUS = 0)
--BEGIN
--PRINT 'SIR '+ 'SD:' + CONVERT(VARCHAR,@lPolicySectionKey) + 'CovSeq:' + @CoverageSeq + 'LimAmt:' + @ExposureAmount + 'Ded1:'+ @LimitAmount
--UPDATE   Edw_Staging.dbo.STG_CBE_SectionDetail_LLYDS
--SET 
--SelfInsuredRetention_Limit = @ExposureAmount,
--SIR_ExchangeRate = @ExchangeRate, 
--SIR_Trigger  = @cov_flg_1, 
--SIR_Descript_01 = @COV_EXT_REF_1,
--SIR_Descript_02 = @COV_EXT_REF_2 
--FROM  Edw_Staging.dbo.STG_CBE_SectionDetail_LLYDS
--WHERE     lPolicySectionKey = @lPolicySectionKey
--END


--CLOSE SIRList
--DEALLOCATE SIRList

------  5 'Any Other Peril' Update

--DECLARE AOPList CURSOR FOR SELECT 
--lPolicySectionKey,
--1 AS CoverageSeq,
--ExposureAmount,
--LimitAmount,
--ExcessAmount,
--ExchangeRate,
--cov_flg_1,
--COV_FLG_2,
--COV_FLG_3,
--COV_EXT_CD_1,
--COV_EXT_NBR_1,
--COV_EXT_NBR_2,
--COV_EXT_NBR_3
--FROM Edw_Staging.dbo.STG_CBE_Coverage_LLYDS
--WHERE CoverageType = 'Any Other Peril' AND lPolicySectionKey = @lPolicySectionKey
--ORDER BY lPolicySectionKey

--OPEN AOPList
--FETCH NEXT FROM AOPList INTO @lPolicySectionKey,@CoverageSeq,@ExposureAmount,
--@LimitAmount,
--@ExcessAmount,
--@ExchangeRate,
--@cov_flg_1,
--@COV_FLG_2,
--@COV_FLG_3,
--@COV_EXT_CD_1,
--@COV_EXT_NBR_1,
--@COV_EXT_NBR_2,
--@COV_EXT_NBR_3


--IF (@@FETCH_STATUS = 0)
--BEGIN
--PRINT 'AOP '+ 'SD:' + CONVERT(VARCHAR,@lPolicySectionKey) + 'CovSeq:' + @CoverageSeq + 'LimAmt:' + @ExposureAmount + 'Ded1:'+ @LimitAmount
--UPDATE   Edw_Staging.dbo.STG_CBE_SectionDetail_LLYDS
--SET 
--AOP_Sublimit = @ExposureAmount,
--AOP_Aggregate_Limit = @LimitAmount,
--AOP_Deductible = @ExcessAmount,
--AOP_Deduct_Type = @COV_FLG_1,
--AOP__ExchangeRate = @ExchangeRate,
--AOP_PD = @COV_FLG_2 ,
--AOP_Zone = @COV_FLG_3 ,
--AOP_BI = @COV_EXT_CD_1,
--AOP_PER_ded = @COV_EXT_NBR_1,
--AOP_Min_Deductible = @COV_EXT_NBR_2 ,
--AOP_Max_Deductible =  @COV_EXT_NBR_3 
--FROM  Edw_Staging.dbo.STG_CBE_SectionDetail_LLYDS
--WHERE     lPolicySectionKey = @lPolicySectionKey
--END

--CLOSE AOPList
--DEALLOCATE AOPList

------  6 'Quake' Update

--DECLARE QUAKList CURSOR FOR SELECT 
--lPolicySectionKey,
--1 AS CoverageSeq,
--ExposureAmount,
--LimitAmount,
--ExcessAmount,
--ExchangeRate,
--cov_flg_1,
--COV_FLG_2,
--COV_FLG_3,
--COV_EXT_CD_1,
--COV_EXT_NBR_1,
--COV_EXT_NBR_2,
--COV_EXT_NBR_3
--FROM Edw_Staging.dbo.STG_CBE_Coverage_LLYDS
--WHERE CoverageType = 'Quake' AND lPolicySectionKey = @lPolicySectionKey
--ORDER BY lPolicySectionKey

--OPEN QUAKList
--FETCH NEXT FROM QUAKList INTO @lPolicySectionKey,@CoverageSeq,@ExposureAmount,
--@LimitAmount,
--@ExcessAmount,
--@ExchangeRate,
--@cov_flg_1,
--@COV_FLG_2,
--@COV_FLG_3,
--@COV_EXT_CD_1,
--@COV_EXT_NBR_1,
--@COV_EXT_NBR_2,
--@COV_EXT_NBR_3


--IF (@@FETCH_STATUS = 0)
--BEGIN
--PRINT 'QUAK '+ 'SD:' + CONVERT(VARCHAR,@lPolicySectionKey) + 'CovSeq:' + @CoverageSeq + 'LimAmt:' + @ExposureAmount + 'Ded1:'+ @LimitAmount
--UPDATE   Edw_Staging.dbo.STG_CBE_SectionDetail_LLYDS
--SET 
--Quake_OCC_Limit= @ExposureAmount ,
--Quake_Agg_Limit= @LimitAmount  ,
--Quake_deductible = @ExcessAmount  ,
--Quake_ExchangeRate = @ExchangeRate ,
--Quake_PD = @cov_flg_2 ,
--Quake_Zone = @cov_flg_3 ,
--Quake_BI = @COV_EXT_CD_1 ,
--Quake_PER_ded = @COV_EXT_NBR_1 ,
--Quake_Min_Deductible = @COV_EXT_NBR_2 ,
--Quake_Max_Deductible = @COV_EXT_NBR_3 
--FROM  Edw_Staging.dbo.STG_CBE_SectionDetail_LLYDS
--WHERE     lPolicySectionKey = @lPolicySectionKey
--END


--CLOSE QUAKList
--DEALLOCATE QUAKList

------ 7 'Flood' Update

--DECLARE FLODList CURSOR FOR SELECT 
--lPolicySectionKey,
--1 AS CoverageSeq,
--ExposureAmount,
--LimitAmount,
--ExcessAmount,
--ExchangeRate,
--cov_flg_1,
--COV_FLG_2,
--COV_FLG_3,
--COV_EXT_CD_1,
--COV_EXT_NBR_1,
--COV_EXT_NBR_2,
--COV_EXT_NBR_3
--FROM Edw_Staging.dbo.STG_CBE_Coverage_LLYDS
--WHERE CoverageType = 'Flood' AND lPolicySectionKey = @lPolicySectionKey
--ORDER BY lPolicySectionKey


--OPEN FLODList
--FETCH NEXT FROM FLODList INTO @lPolicySectionKey,@CoverageSeq,@ExposureAmount,
--@LimitAmount,
--@ExcessAmount,
--@ExchangeRate,
--@cov_flg_1,
--@COV_FLG_2,
--@COV_FLG_3,
--@COV_EXT_CD_1,
--@COV_EXT_NBR_1,
--@COV_EXT_NBR_2,
--@COV_EXT_NBR_3


--IF (@@FETCH_STATUS = 0)
--BEGIN
--PRINT 'FLOD '+ 'SD:' + CONVERT(VARCHAR,@lPolicySectionKey) + 'CovSeq:' + @CoverageSeq + 'LimAmt:' + @ExposureAmount + 'Ded1:'+ @LimitAmount
--UPDATE   Edw_Staging.dbo.STG_CBE_SectionDetail_LLYDS
--SET 
--Flood_Occ_Limit = @ExposureAmount,
--Flood_Agg_Limit = @LimitAmount ,
--Flood_Deductible = @ExcessAmount ,
--Flood_ExchangeRate = @ExchangeRate ,
--Flood_PD = @cov_flg_2 ,
--Flood_Zone = @cov_flg_3 ,
--Flood_BI = @COV_EXT_CD_1 ,
--Flood_PER_ded = @COV_EXT_NBR_1,
--Flood_Min_Deductible = @COV_EXT_NBR_2 ,
--Flood_Max_Deductible = @COV_EXT_NBR_3 
--FROM  Edw_Staging.dbo.STG_CBE_SectionDetail_LLYDS
--WHERE     lPolicySectionKey = @lPolicySectionKey
--END


--CLOSE FLODList
--DEALLOCATE FLODList

------  8  'Machinery Breakdown' Update

--DECLARE MBList CURSOR FOR SELECT 
--lPolicySectionKey,
--1 AS CoverageSeq,
--ExposureAmount,
--LimitAmount,
--ExcessAmount,
--ExchangeRate,
--cov_flg_1,
--COV_FLG_2,
--COV_FLG_3,
--COV_EXT_CD_1,
--COV_EXT_NBR_1,
--COV_EXT_NBR_2,
--COV_EXT_NBR_3
--FROM Edw_Staging.dbo.STG_CBE_Coverage_LLYDS
--WHERE CoverageType = 'Machinery Breakdown' AND lPolicySectionKey = @lPolicySectionKey
--ORDER BY lPolicySectionKey

--OPEN MBList
--FETCH NEXT FROM MBList INTO @lPolicySectionKey,@CoverageSeq,@ExposureAmount,
--@LimitAmount,
--@ExcessAmount,
--@ExchangeRate,
--@cov_flg_1,
--@COV_FLG_2,
--@COV_FLG_3,
--@COV_EXT_CD_1,
--@COV_EXT_NBR_1,
--@COV_EXT_NBR_2,
--@COV_EXT_NBR_3


--IF (@@FETCH_STATUS = 0)
--BEGIN
--PRINT 'MB '+ 'SD:' + CONVERT(VARCHAR,@lPolicySectionKey) + 'CovSeq:' + @CoverageSeq + 'LimAmt:' + @ExposureAmount + 'Ded1:'+ @LimitAmount
--UPDATE   Edw_Staging.dbo.STG_CBE_SectionDetail_LLYDS
--SET 
--Machinery_Breakdown_Sublimit = @ExposureAmount ,
--Machinery_Breakdown_Aggregate_Limit = @LimitAmount ,
--Machinery_Breakdown_Deductible = @ExcessAmount ,
--Machinery_Breakdown_Deduct_Type = @cov_flg_1 ,
--Machinery_Breakdown_PD = @cov_flg_2 ,
--Machinery_Breakdown_Zone = @cov_flg_3 ,
--Machinery_Breakdown_BI = @COV_EXT_CD_1 ,
--Machinery_Breakdown_PER_ded = @COV_EXT_NBR_1 ,
--Machinery_Breakdown_Min_Deductible = @COV_EXT_NBR_2 ,
--Machinery_Breakdown_Max_Deductible = @COV_EXT_NBR_3 ,
--Machinery_Breakdown_ExchangeRate = @ExchangeRate 
--FROM  Edw_Staging.dbo.STG_CBE_SectionDetail_LLYDS
--WHERE     lPolicySectionKey = @lPolicySectionKey
--END

--CLOSE MBList
--DEALLOCATE MBList


------   9  'Wind' Update

--DECLARE WINDList CURSOR FOR SELECT 
--lPolicySectionKey,
--1 AS CoverageSeq,
--ExposureAmount,
--LimitAmount,
--ExcessAmount,
--ExchangeRate,
--cov_flg_1,
--COV_FLG_2,
--COV_FLG_3,
--COV_EXT_CD_1,
--COV_EXT_NBR_1,
--COV_EXT_NBR_2,
--COV_EXT_NBR_3
--FROM Edw_Staging.dbo.STG_CBE_Coverage_LLYDS
--WHERE CoverageType = 'Wind' AND lPolicySectionKey = @lPolicySectionKey
--ORDER BY lPolicySectionKey

--OPEN WINDList
--FETCH NEXT FROM WINDList INTO @lPolicySectionKey,@CoverageSeq,@ExposureAmount,
--@LimitAmount,
--@ExcessAmount,
--@ExchangeRate,
--@cov_flg_1,
--@COV_FLG_2,
--@COV_FLG_3,
--@COV_EXT_CD_1,
--@COV_EXT_NBR_1,
--@COV_EXT_NBR_2,
--@COV_EXT_NBR_3


--IF (@@FETCH_STATUS = 0)
--BEGIN
--PRINT 'WIND '+ 'SD:' + CONVERT(VARCHAR,@lPolicySectionKey) + 'CovSeq:' + @CoverageSeq + 'LimAmt:' + @ExposureAmount + 'Ded1:'+ @LimitAmount
--UPDATE   Edw_Staging.dbo.STG_CBE_SectionDetail_LLYDS
--SET 
--Wind_Occ_Limit = @ExposureAmount   ,
--Wind_Agg_Limit = @LimitAmount  ,
--Wind_Deductible = @ExcessAmount ,
--Wind_ExchangeRate = @ExchangeRate ,
--Wind_PD = @cov_flg_2 ,
--Wind_Zone = @cov_flg_3 ,
--Wind_BI = @COV_EXT_CD_1 ,
--Wind_Per_ded = @COV_EXT_NBR_1 ,
--Wind_Min_Deductible = @COV_EXT_NBR_2 ,
--Wind_Max_Deductible = @COV_EXT_NBR_3 
--FROM  Edw_Staging.dbo.STG_CBE_SectionDetail_LLYDS
--WHERE     lPolicySectionKey = @lPolicySectionKey
--END


--CLOSE WINDList
--DEALLOCATE WINDList


--FETCH NEXT FROM SDList INTO @lPolicySectionKey
--END    ----Outer While End
--CLOSE SDList
--DEALLOCATE SDList


END TRY

BEGIN CATCH
EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
END CATCH

SET NOCOUNT OFF

END























