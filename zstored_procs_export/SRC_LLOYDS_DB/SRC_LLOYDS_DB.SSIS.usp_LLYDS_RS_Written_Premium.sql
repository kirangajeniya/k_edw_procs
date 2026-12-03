-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_LLYDS_RS_Written_Premium




CREATE PROCEDURE [SSIS].[usp_LLYDS_RS_Written_Premium]



AS

BEGIN

/**********************************************************************************************************
* SP Name:usp_LLYDS_RS_Written_Premium
* Parameters: None
*			
*  
* Purpose:	Populate Written Premium for LLoyds Direct Policies





*              
* 
*			
* Created By: rmotiani
* Created On: 07/24/2009
* Modified by:  10/02/2012	Simon Assender	Added Combined Ratio

*********************************************************************************************************/


SET NOCOUNT ON

DECLARE @vsPrintMessage NVARCHAR(2000)='',@vsSQL AS NVARCHAR(MAX)

    DECLARE @v_process_name VARCHAR(100) ,
        @v_last_processed_event_id BIGINT ,
        @v_max_event_id BIGINT ,
        @v_process_start_datetime DATETIME ,
        @v_process_end_datetime DATETIME ,
        @v_rows_processed BIGINT ,
        @v_data_datetime DATETIME ,
        @v_user_message VARCHAR(8000) ,
        @v_error INT ,
        @v_error_severity INT ,
        @v_error_state INT ,
        @v_object_name VARCHAR(50)

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

BEGIN TRY

BEGIN TRANSACTION

SET @vsPrintMessage =  'Delete Lloyds records'

IF EXISTS (SELECT 1 FROM EDW_PREPROD.WHSUSR.RS_WRITTEN_PREMIUM WHERE DIRECT_MSTR_PLCY_OID LIKE 'L%')
BEGIN

DELETE FROM EDW_PREPROD.WHSUSR.RS_WRITTEN_PREMIUM WHERE DIRECT_MSTR_PLCY_OID LIKE 'L%'

END


SET @vsPrintMessage =  'Create Columns'

IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_WRITTEN_PREMIUM') and name='WRITTEN_NET_PREMIUM_ORIG')
ALTER TABLE EDW_PREPROD.whsusr.RS_WRITTEN_PREMIUM ADD WRITTEN_NET_PREMIUM_ORIG DECIMAL(22,2) DEFAULT 0.00 NOT NULL


IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_WRITTEN_PREMIUM') and name='WRITTEN_NET_PREMIUM_USD')
ALTER TABLE EDW_PREPROD.whsusr.RS_WRITTEN_PREMIUM ADD WRITTEN_NET_PREMIUM_USD DECIMAL(22,2) DEFAULT 0.00 NOT NULL

IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_WRITTEN_PREMIUM') and name='WRITTEN_PREMIUM_USD_CENTPERCENT')
ALTER TABLE EDW_PREPROD.whsusr.RS_WRITTEN_PREMIUM ADD WRITTEN_PREMIUM_USD_CENTPERCENT DECIMAL(22,2) DEFAULT 0.00 NOT NULL

IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_WRITTEN_PREMIUM') and name='WRITTEN_PREMIUM_ORIG_CENTPERCENT')
ALTER TABLE EDW_PREPROD.whsusr.RS_WRITTEN_PREMIUM ADD WRITTEN_PREMIUM_ORIG_CENTPERCENT DECIMAL(22,2) DEFAULT 0.00 NOT NULL


IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_WRITTEN_PREMIUM') and name='WRITTEN_PREMIUM_USD_CENTPERCENT')
ALTER TABLE EDW_PREPROD.whsusr.RS_WRITTEN_PREMIUM ADD WRITTEN_PREMIUM_USD_CENTPERCENT DECIMAL(22,2) DEFAULT 0.00 NOT NULL


IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_WRITTEN_PREMIUM') and name='WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT')
ALTER TABLE EDW_PREPROD.whsusr.RS_WRITTEN_PREMIUM ADD WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT DECIMAL(22,2) DEFAULT 0.00 NOT NULL


IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_WRITTEN_PREMIUM') and name='WRITTEN_NET_PREMIUM_USD_CENTPERCENT')
ALTER TABLE EDW_PREPROD.whsusr.RS_WRITTEN_PREMIUM ADD WRITTEN_NET_PREMIUM_USD_CENTPERCENT DECIMAL(22,2) DEFAULT 0.00 NOT NULL


IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_WRITTEN_PREMIUM') and name='REV_CD_OID')
ALTER TABLE EDW_PREPROD.whsusr.RS_WRITTEN_PREMIUM ADD REV_CD_OID VARCHAR(10)

IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_WRITTEN_PREMIUM') and name='REV_CD_PCT')
ALTER TABLE EDW_PREPROD.whsusr.RS_WRITTEN_PREMIUM ADD REV_CD_PCT NUMERIC(5,2) DEFAULT 0.00 NOT NULL ---this is the deduction percentage


IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_WRITTEN_PREMIUM') and name='WRTN_LN_PCT')
ALTER TABLE EDW_PREPROD.whsusr.RS_WRITTEN_PREMIUM ADD WRTN_LN_PCT NUMERIC(18,8) DEFAULT 0.00 NOT NULL ---this is the deduction percentage


IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_WRITTEN_PREMIUM') and name='EST_LN_PCT')
ALTER TABLE EDW_PREPROD.whsusr.RS_WRITTEN_PREMIUM ADD EST_LN_PCT NUMERIC(18,8) DEFAULT 0.00 NOT NULL ---this is the deduction percentage

IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_WRITTEN_PREMIUM') and name='EST_SNG_PCT')
ALTER TABLE EDW_PREPROD.whsusr.RS_WRITTEN_PREMIUM ADD EST_SNG_PCT NUMERIC(18,8) DEFAULT 0.00 NOT NULL ---this is the deduction percentage

IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_WRITTEN_PREMIUM') and name='AUDIT_NBR')
ALTER TABLE EDW_PREPROD.whsusr.RS_WRITTEN_PREMIUM ADD AUDIT_NBR NUMERIC(20,0) DEFAULT 0 NOT NULL---this is the deduction percentage

IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_WRITTEN_PREMIUM') and name='FINANCIALS_BOOKED_EXCHANGE_RATE')
ALTER TABLE EDW_PREPROD.whsusr.RS_WRITTEN_PREMIUM ADD FINANCIALS_BOOKED_EXCHANGE_RATE DECIMAL(22,9) DEFAULT 0.00 NOT NULL---this is the deduction percentage

---PLCY LEVEL COLUMNS
IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_WRITTEN_PREMIUM') and name='PLCY_ORIG_CURR_CD')
ALTER TABLE EDW_PREPROD.whsusr.RS_WRITTEN_PREMIUM ADD PLCY_ORIG_CURR_CD VARCHAR(200) NULL---this is the deduction percentage

IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_WRITTEN_PREMIUM') and name='PLCY_EFF_EXCHANGE_RATE')
ALTER TABLE EDW_PREPROD.whsusr.RS_WRITTEN_PREMIUM ADD PLCY_EFF_EXCHANGE_RATE DECIMAL(22,9) NULL---this is the deduction percentage

IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_WRITTEN_PREMIUM') and name='PLCY_WRITTEN_PREMIUM_ORIG')
ALTER TABLE EDW_PREPROD.whsusr.RS_WRITTEN_PREMIUM ADD PLCY_WRITTEN_PREMIUM_ORIG DECIMAL(22,2) NULL---this is the deduction percentage

IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_WRITTEN_PREMIUM') and name='PLCY_WRITTEN_NET_PREMIUM_ORIG')
ALTER TABLE EDW_PREPROD.whsusr.RS_WRITTEN_PREMIUM ADD PLCY_WRITTEN_NET_PREMIUM_ORIG DECIMAL(22,2) NULL---this is the deduction percentage

IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_WRITTEN_PREMIUM') and name='PLCY_WRITTEN_PREMIUM_ORIG_CENTPERCENT')
ALTER TABLE EDW_PREPROD.whsusr.RS_WRITTEN_PREMIUM ADD PLCY_WRITTEN_PREMIUM_ORIG_CENTPERCENT DECIMAL(22,2) NULL---this is the deduction percentage
							
IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_WRITTEN_PREMIUM') and name='PLCY_WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT')
ALTER TABLE EDW_PREPROD.whsusr.RS_WRITTEN_PREMIUM ADD PLCY_WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT DECIMAL(22,2) NULL---this is the deduction percentage
						
---add signed line%


IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_WRITTEN_PREMIUM') and name='SGN_LN_PCT')
ALTER TABLE EDW_PREPROD.whsusr.RS_WRITTEN_PREMIUM ADD SGN_LN_PCT NUMERIC(18,8) DEFAULT 0.00 NOT NULL ---this is the signing percentage that comes in


IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_WRITTEN_PREMIUM') and name='ACTL_SGN_LN_PCT')
ALTER TABLE EDW_PREPROD.whsusr.RS_WRITTEN_PREMIUM ADD ACTL_SGN_LN_PCT NUMERIC(18,8) DEFAULT 0.00 NOT NULL ---this is the signing percentage that comes in

IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_WRITTEN_PREMIUM') and name='ACTL_SGN_ORDER_PCT')
ALTER TABLE EDW_PREPROD.whsusr.RS_WRITTEN_PREMIUM ADD ACTL_SGN_ORDER_PCT NUMERIC(18,8) DEFAULT 0.00 NOT NULL ---this is the signing percentage that comes in


IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_WRITTEN_PREMIUM') and name='COMBINED_RATIO')
ALTER TABLE EDW_PREPROD.whsusr.RS_WRITTEN_PREMIUM ADD COMBINED_RATIO NUMERIC(18,2) DEFAULT 0.00 NULL ---this is the signing percentage that comes in


SET @vsPrintMessage =  'Update Columns'


SET @vsSQL=
'
UPDATE EDW_PREPROD.whsusr.RS_WRITTEN_PREMIUM
SET REV_CD_OID=(SELECT BE_ID FROM EDW_PREPROD.dbo.ATT_REV_CD WHERE REV_CD_CD=''PRM''
AND END_DATE=''12/31/9999'')
'
EXEC (@vsSQL)

--PRINT @vsSQL


/**********************************

Define Transaction TDS
**********************************/


SET @vsPrintMessage =  'Refresh STG_CBE_Written_Premium_LLYDS '

TRUNCATE TABLE EDW_Staging.dbo.STG_CBE_Written_Premium_LLYDS

--ALTER TABLE EDW_Staging.dbo.STG_CBE_Written_Premium_LLYDS
--ADD lPolicyLiabilityKey INT,lPolicyLiabilityDeductionKey INT



;WITH CTE_Written_Premium
AS
(
SELECT
lPolicySectionKey                           = SD.lPolicySectionKey,
lOriginalPolicySectionKey                   = SD.lOriginalPolicySectionKey,
lPolicyActivityKey                          = PA.lPolicyActivityKey,
lPolicyLiabilityKey                         = PL.lPolicyLiabilityKey,
lPolicyLiabilityDeductionKey                = 0,
DIRECT_MSTR_PLCY                            = SD.SectionDetailCode,
---PLCY LEVEL
PLCY_ORIG_CURR_CD                           = pcurrency.OriginalCurrencyCode,--SD.OriginalCurrency,
PLCY_EFF_EXCHANGE_RATE                      = CAST(0 AS DECIMAL(22,9)),
PLCY_WRITTEN_PREMIUM_ORIG                   = CAST(0 AS DECIMAL(22,2)),
PLCY_WRITTEN_NET_PREMIUM_ORIG               = CAST(0 AS DECIMAL(22,2)),
PLCY_WRITTEN_PREMIUM_ORIG_CENTPERCENT       = CAST(0 AS DECIMAL(22,2)),
PLCY_WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT   = CAST(0 AS DECIMAL(22,2)),
---TRANSACTION LEVEL
ORIG_ORIG_CURR_CD                           = currency.OriginalCurrencyCode,
WRITTEN_PREMIUM_UPDATE_DA_CD                = SD.Written_Premium_Update_Day_,
TRANSACTION_REFERENCE                       = CONVERT(VARCHAR,PL.lPolicyLiabilityKey),---this has to change
TRANSACTION_DATE                            = CAST(CONVERT(VARCHAR,SD.Kalido_TransactionDateTime,120) AS DATETIME),
CovEndNum                                   = SD.SectionDetailEndorsementNumber,
FINANCIALS_EXCHANGE_RATE                    = CAST(currency.DROE AS DECIMAL(22,9)),
FINANCIALS_BOOKED_EXCHANGE_RATE             = CAST(PL.dLiabilityPremiumROE AS DECIMAL(22,9)),
WRITTEN_PREMIUM_ORIG                        = CASE WHEN SD.SectionStatus='VOID' OR SD.SectionStatus LIKE 'Quote%' OR SD.SectionStatus ='Declined'THEN 0 ELSE CAST(((PS.dActualEstimatedLinePC/100)  * (COALESCE(PL.dTotalRatedPremium100,0))) AS DECIMAL(22,2)) END,
WRITTEN_PREMIUM_USD                         = CASE WHEN SD.SectionStatus='VOID' OR SD.SectionStatus LIKE 'Quote%' OR SD.SectionStatus ='Declined'THEN 0  ELSE CAST(((PS.dActualEstimatedLinePC/(PL.dLiabilityPremiumROE*100))  * (COALESCE(PL.dTotalRatedPremium100,0))) AS DECIMAL(22,2)) END,
WRITTEN_NET_PREMIUM_ORIG                    = CASE WHEN SD.SectionStatus='VOID' OR SD.SectionStatus LIKE 'Quote%' OR SD.SectionStatus ='Declined'THEN 0 ELSE CAST(((PS.dActualEstimatedLinePC/100)  * (COALESCE(PL.dTotalRatedPremium100,0))) AS DECIMAL(22,2)) END,
WRITTEN_NET_PREMIUM_USD                     = CASE WHEN SD.SectionStatus='VOID' OR SD.SectionStatus LIKE 'Quote%' OR SD.SectionStatus ='Declined'THEN 0  ELSE CAST(((PS.dActualEstimatedLinePC/(PL.dLiabilityPremiumROE*100))  * (COALESCE(PL.dTotalRatedPremium100,0))) AS DECIMAL(22,2)) END,
WRITTEN_PREMIUM_ORIG_CENTPERCENT            = CASE WHEN SD.SectionStatus='VOID' OR SD.SectionStatus LIKE 'Quote%' OR SD.SectionStatus ='Declined'THEN 0  ELSE CAST(((COALESCE(PL.dTotalRatedPremium100,0))) AS DECIMAL(22,2)) END,
WRITTEN_PREMIUM_USD_CENTPERCENT             = CASE WHEN SD.SectionStatus='VOID' OR SD.SectionStatus LIKE 'Quote%' OR SD.SectionStatus ='Declined'THEN 0  ELSE CAST(((1/PL.dLiabilityPremiumROE)  * (COALESCE(PL.dTotalRatedPremium100,0))) AS DECIMAL(22,2)) END,
WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT        = CASE WHEN SD.SectionStatus='VOID' OR SD.SectionStatus LIKE 'Quote%' OR SD.SectionStatus ='Declined'THEN 0  ELSE CAST(((COALESCE(PL.dTotalRatedPremium100,0))) AS DECIMAL(22,2)) END,
WRITTEN_NET_PREMIUM_USD_CENTPERCENT         = CASE WHEN SD.SectionStatus='VOID' OR SD.SectionStatus LIKE 'Quote%' OR SD.SectionStatus ='Declined'THEN 0  ELSE CAST(((1/PL.dLiabilityPremiumROE)  * (COALESCE(PL.dTotalRatedPremium100,0))) AS DECIMAL(22,2)) END,
REV_CD_CD                                   ='PRM',---premium,
REV_CD_PCT                                  = CAST(dDeductionsPC AS DECIMAL(5,2)),
WRTN_LN_PCT                                 = CAST(ISNULL(PS.dWrittenLinePC,0) AS DECIMAL(18,8)),
EST_LN_PCT                                  = CAST(ISNULL(PS.dActualEstimatedLinePC,0) AS DECIMAL(18,8)),
EST_SNG_PCT                                 = CAST(ISNULL(PS.dEstimatedSigningDownPC,0) AS DECIMAL(18,8)),
SGN_LN_PCT                                  = CAST(ISNULL(PS.dActualSignedLinePC,0) AS DECIMAL(18,8)),
ACTL_SGN_LN_PCT                             = ISNULL(PS.dSignedLinePC,0),
ACTL_SGN_ORDER_PCT                          = ISNULL(PS.dSignedOrderPC,0),
COMBINED_RATIO                              = ISNULL(PS.dAWCombinedRatio,0)         
FROM EDW_Staging.dbo.STG_CBE_SectionDetail_LLYDS SD
INNER JOIN SRC_LLOYDS_DB.dbo.PolicySection PS
ON SD.lPolicySectionKey=PS.lPolicySectionKey
INNER JOIN SRC_LLOYDS_DB.dbo.PolicyLiability PL
ON PL.lPolicySectionKey = SD.lPolicySectionKey
INNER JOIN SRC_LLOYDS_DB.dbo.PolicyActivity PA
ON PA.lPolicyActivityKey=PS.lPolicyActivityKey
LEFT JOIN EDW_Staging.dbo.STG_CBE_OriginalCurrency_LLYDS currency
ON PL.lLiabilityPremiumCcyKey=currency.lCurrencyKey
LEFT JOIN EDW_Staging.dbo.STG_CBE_OriginalCurrency_LLYDS pcurrency
ON PA.lPolicyActivityCurrencyKey=pcurrency.lcurrencykey
--LEFT JOIN EDW_Staging.dbo.STG_CBE_OriginalCurrency_LLYDS pcurr
--ORDER BY SD.SectionDetailCode
--select * from PolicySection where ssectionreference='P00083L10AA'
--select dTotalRatedPremium100,* from PolicyLiability where lPolicySectionKey in (112,148)
UNION ALL
/**************************
Deductions
**************************/
SELECT
lPolicySectionKey                           = SD.lPolicySectionKey,
lOriginalPolicySectionKey                   = SD.lOriginalPolicySectionKey,
lPolicyActivityKey                          = PA.lPolicyActivityKey,
lPolicyLiabilityKey                         = PL.lPolicyLiabilityKey,
lPolicyLiabilityDeductionKey                = PLD.lPolicyLiabilityDeductionKey,
DIRECT_MSTR_PLCY                            = SD.SectionDetailCode,
---PLCY LEVEL
PLCY_ORIG_CURR_CD                           = pcurrency.OriginalCurrencyCode,--SD.OriginalCurrency,
PLCY_EFF_EXCHANGE_RATE                      = CAST(0 AS DECIMAL(22,9)),
PLCY_WRITTEN_PREMIUM_ORIG                   = CAST(0 AS DECIMAL(22,2)),
PLCY_WRITTEN_NET_PREMIUM_ORIG               = CAST(0 AS DECIMAL(22,2)),
PLCY_WRITTEN_PREMIUM_ORIG_CENTPERCENT       = CAST(0 AS DECIMAL(22,2)),
PLCY_WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT   = CAST(0 AS DECIMAL(22,2)),
--TRANSACTION LEVEL
ORIG_ORIG_CURR_CD                           = currency.OriginalCurrencyCode,
WRITTEN_PREMIUM_UPDATE_DA_CD                = SD.Written_Premium_Update_Day_,
TRANSACTION_REFERENCE                       = CONVERT(VARCHAR,PL.lPolicyLiabilityKey) + REPLICATE('0',10-LEN(CONVERT(VARCHAR,PLD.lPolicyDeductionKey))) + CONVERT(VARCHAR,PLD.lPolicyDeductionKey),---this has to change
TRANSACTION_DATE                            = CAST(CONVERT(VARCHAR,SD.Kalido_TransactionDateTime,120) AS DATETIME),
CovEndNum                                   = SD.SectionDetailEndorsementNumber,
FINANCIALS_EXCHANGE_RATE                    = CAST(currency.DROE AS DECIMAL(22,9)),
FINANCIALS_BOOKED_EXCHANGE_RATE             = CAST(PLD.dPolicyInterestDeductionROE AS DECIMAL(22,9)),
WRITTEN_PREMIUM_ORIG                        = 0,
WRITTEN_PREMIUM_USD                         = 0,
WRITTEN_NET_PREMIUM_ORIG                    = CASE WHEN SD.SectionStatus='VOID' OR SD.SectionStatus LIKE 'Quote%' OR SD.SectionStatus ='Declined'THEN 0  ELSE ((CASE PLD.bAddition WHEN -1 THEN 1 ELSE -1 END) * CAST(PLD.dDeductionAmountW AS DECIMAL(22,2))) END,
WRITTEN_NET_PREMIUM_USD                     = CASE WHEN SD.SectionStatus='VOID' OR SD.SectionStatus LIKE 'Quote%' OR SD.SectionStatus ='Declined' OR PLD.dPolicyInterestDeductionROE = 0 THEN 0  ELSE ((CASE PLD.bAddition WHEN -1 THEN 1 ELSE -1 END) * CAST((PLD.dDeductionAmountW/PLD.dPolicyInterestDeductionROE) AS DECIMAL(22,2))) END,
WRITTEN_PREMIUM_ORIG_CENTPERCENT            = 0,
WRITTEN_PREMIUM_USD_CENTPERCENT             = 0,
WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT        = CASE WHEN SD.SectionStatus='VOID' OR SD.SectionStatus LIKE 'Quote%' OR SD.SectionStatus ='Declined' OR PS.dActualEstimatedLinePC = 0 THEN 0  ELSE ((CASE PLD.bAddition WHEN -1 THEN 1 ELSE -1 END)  * CAST((PLD.dDeductionAmountW*100)/PS.dActualEstimatedLinePC AS DECIMAL(22,2))) END,
WRITTEN_NET_PREMIUM_USD_CENTPERCENT         = CASE WHEN SD.SectionStatus='VOID' OR SD.SectionStatus LIKE 'Quote%' OR SD.SectionStatus ='Declined' OR PLD.dPolicyInterestDeductionROE = 0 OR PS.dActualEstimatedLinePC = 0 THEN 0  ELSE ((CASE PLD.bAddition WHEN -1 THEN 1 ELSE -1 END)  * CAST(((PLD.dDeductionAmountW*100)/PS.dActualEstimatedLinePC/PLD.dPolicyInterestDeductionROE) AS DECIMAL(22,2))) END,
REV_CD_CD                                   = COALESCE(TOD.RevenueCode,'-9999'),
REV_CD_PCT                                  = CAST(ISNULL(PLD.DeductionPC,0) AS DECIMAL(5,2)),
WRTN_LN_PCT                                 = CAST(ISNULL(PS.dWrittenLinePC,0) AS DECIMAL(18,8)),
EST_LN_PCT                                  = CAST(ISNULL(PS.dActualEstimatedLinePC,0) AS DECIMAL(18,8)),
EST_SNG_PCT                                 = CAST(ISNULL(PS.dEstimatedSigningDownPC,0) AS DECIMAL(18,8)),
SGN_LN_PCT                                  = CAST(ISNULL(PS.dActualSignedLinePC,0) AS DECIMAL(18,8)),
ACTL_SGN_LN_PCT                             = ISNULL(PS.dSignedLinePC,0),
ACTL_SGN_ORDER_PCT                          = ISNULL(PS.dSignedOrderPC,0),
COMBINED_RATIO                              = ISNULL(PS.dAWCombinedRatio,0)
FROM EDW_Staging.dbo.STG_CBE_SectionDetail_LLYDS SD
INNER JOIN SRC_LLOYDS_DB.dbo.PolicySection PS
ON SD.lPolicySectionKey=PS.lPolicySectionKey
INNER JOIN SRC_LLOYDS_DB.dbo.PolicyLiability PL
ON PL.lPolicySectionKey = SD.lPolicySectionKey
JOIN SRC_LLOYDS_DB.dbo.PolicyLiabilityDeduction PLD
ON PL.lPolicyLiabilityKey=PLD.lPolicyLiabilityKey
INNER JOIN SRC_LLOYDS_DB.dbo.PolicyActivity PA
ON PA.lPolicyActivityKey=PS.lPolicyActivityKey
LEFT JOIN EDW_Staging.dbo.STG_CBE_OriginalCurrency_LLYDS currency
ON PLD.lPolicyInterestDeductionCcyKey=currency.lCurrencyKey
LEFT JOIN EDW_Staging.dbo.STG_CBE_RevenueCode_LLYDS TOD
ON PLD.lTypeOfDeductionKey=TOD.lTypeOfDeductionKey
LEFT JOIN EDW_Staging.dbo.STG_CBE_OriginalCurrency_LLYDS pcurrency
ON PA.lPolicyActivityCurrencyKey=pcurrency.lcurrencykey
)

--Validation Queries
--select * from EDW_Staging.dbo.STG_CBE_Written_Premium_LLYDS where PLCY_ORIG_CURR_CD <> ORIG_ORIG_CURR_CD
--select sSectionReference,lSectionPremiumCcyKey,lWrittenLineCurrencyKey,* from PolicySection where lPolicySectionKey=15
--select lPolicyCurrencyKey from Policy where lPolicyKey=89
--select lLiabilityPremiumCcyKey,lPolicySectionKey,* from PolicyLiability where lPolicyKey=89
--select sSectionReference,lSectionPremiumCcyKey,lWrittenLineCurrencyKey,* from PolicySection where lPolicySectionKey=118
--select * from PolicyActivity where lPolicyFolderKey=89
--select * from policyfolder


INSERT INTO EDW_Staging.dbo.STG_CBE_Written_Premium_LLYDS 
(
	lPolicySectionKey
	,lOriginalPolicySectionKey
	,lPolicyActivityKey
	,lPolicyLiabilityKey
	,lPolicyLiabilityDeductionKey
	,DIRECT_MSTR_PLCY
	---PLCY LEVEL
	,PLCY_ORIG_CURR_CD
	,PLCY_EFF_EXCHANGE_RATE
	,PLCY_WRITTEN_PREMIUM_ORIG
	,PLCY_WRITTEN_NET_PREMIUM_ORIG
	,PLCY_WRITTEN_PREMIUM_ORIG_CENTPERCENT
	,PLCY_WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT
	,ORIG_ORIG_CURR_CD
	,WRITTEN_PREMIUM_UPDATE_DA_CD
	,TRANSACTION_REFERENCE
	,TRANSACTION_DATE
	,CovEndNum
	,FINANCIALS_EXCHANGE_RATE
	,FINANCIALS_BOOKED_EXCHANGE_RATE
	,WRITTEN_PREMIUM_ORIG
	,WRITTEN_PREMIUM_USD
	,WRITTEN_NET_PREMIUM_ORIG
	,WRITTEN_NET_PREMIUM_USD
	,WRITTEN_PREMIUM_ORIG_CENTPERCENT
	,WRITTEN_PREMIUM_USD_CENTPERCENT
	,WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT
	,WRITTEN_NET_PREMIUM_USD_CENTPERCENT
	,REV_CD_CD
	,REV_CD_PCT
	,WRTN_LN_PCT
	,EST_LN_PCT
	,EST_SNG_PCT
	,SGN_LN_PCT
	,ACTL_SGN_LN_PCT
	,ACTL_SGN_ORDER_PCT	
	,COMBINED_RATIO
)

SELECT
lPolicySectionKey
	,lOriginalPolicySectionKey
	,lPolicyActivityKey
	,lPolicyLiabilityKey
	,lPolicyLiabilityDeductionKey
	,DIRECT_MSTR_PLCY
	---PLCY LEVEL
	,PLCY_ORIG_CURR_CD
	,PLCY_EFF_EXCHANGE_RATE
	,PLCY_WRITTEN_PREMIUM_ORIG
	,PLCY_WRITTEN_NET_PREMIUM_ORIG
	,PLCY_WRITTEN_PREMIUM_ORIG_CENTPERCENT
	,PLCY_WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT
	,ORIG_ORIG_CURR_CD
	,WRITTEN_PREMIUM_UPDATE_DA_CD
	,TRANSACTION_REFERENCE
	,TRANSACTION_DATE
	,CovEndNum
	,FINANCIALS_EXCHANGE_RATE
	,FINANCIALS_BOOKED_EXCHANGE_RATE
	,WRITTEN_PREMIUM_ORIG
	,WRITTEN_PREMIUM_USD
	,WRITTEN_NET_PREMIUM_ORIG
	,WRITTEN_NET_PREMIUM_USD
	,WRITTEN_PREMIUM_ORIG_CENTPERCENT
	,WRITTEN_PREMIUM_USD_CENTPERCENT
	,WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT
	,WRITTEN_NET_PREMIUM_USD_CENTPERCENT
	,REV_CD_CD
	,REV_CD_PCT
	,WRTN_LN_PCT
	,EST_LN_PCT
	,EST_SNG_PCT
	,SGN_LN_PCT
	,ACTL_SGN_LN_PCT
	,ACTL_SGN_ORDER_PCT	
	,COMBINED_RATIO
FROM CTE_Written_Premium
--WHERE COMBINED_RATIO <> 0 

SET @vsPrintMessage =  'Populate WHSUSR.RS_WRITTEN_PREMIUM'


--select ssectionreference,lPolicyLiabilityKey,WRITTEN_PREMIUM_ORIG,WRITTEN_NET_PREMIUM_ORIG,WRITTEN_PREMIUM_USD,
--WRITTEN_NET_PREMIUM_USD,WRITTEN_PREMIUM_ORIG_CENTPERCENT,WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT,WRITTEN_PREMIUM_USD_CENTPERCENT,WRITTEN_NET_PREMIUM_USD_CENTPERCENT
--FROM EDW_Staging.dbo.STG_CBE_Written_Premium_LLYDS l
--inner join SRC_LLOYDS_DB.dbo.PolicySection ps
--on ps.lPolicySectionKey=l.lPolicySectionKey
--where WRITTEN_PREMIUM_ORIG=WRITTEN_NET_PREMIUM_ORIG
--and lpolicyliabilitydeductionkey=0
----and sSectionReference='P00022H10AA'

--select * from EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX
--where Written_Premium_Net_Original=Written_Premium_Original







UPDATE TDS
SET WRITTEN_NET_PREMIUM_ORIG=WRITTEN_PREMIUM_ORIG + ISNULL(DED.DeductionOrig,0)
,WRITTEN_NET_PREMIUM_USD=WRITTEN_PREMIUM_USD + ISNULL(DED.DeductionUSD,0)
,WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT=WRITTEN_PREMIUM_ORIG_CENTPERCENT + ISNULL(DED.DeductionCentPercentOrig,0)
,WRITTEN_NET_PREMIUM_USD_CENTPERCENT=WRITTEN_PREMIUM_USD_CENTPERCENT + ISNULL(DED.DeductionCentPercentUSD,0)
FROM EDW_Staging.dbo.STG_CBE_Written_Premium_LLYDS  TDS
LEFT JOIN
(
	SELECT lPolicyLiabilityKey
	,SUM(WRITTEN_PREMIUM_ORIG) AS DeductionOrig
	,SUM(WRITTEN_PREMIUM_USD) AS DeductionUSD
	,SUM(WRITTEN_PREMIUM_ORIG_CENTPERCENT) AS DeductionCentPercentOrig
	,SUM(WRITTEN_PREMIUM_USD_CENTPERCENT) AS DeductionCentPercentUSD
	FROM EDW_Staging.dbo.STG_CBE_Written_Premium_LLYDS TDS
	WHERE lPolicyLiabilityDeductionKey <> 0
	--and sectionreference='P00064H10AA'
	GROUP BY lPolicyLiabilityKey

)DED

ON TDS.lPolicyLiabilityKey=DED.lPolicyLiabilityKey
WHERE TDS.lPolicyLiabilityDeductionKey=0



UPDATE TDS
SET
PLCY_WRITTEN_PREMIUM_ORIG=CASE WHEN TDS.PLCY_ORIG_CURR_CD <> TDS.ORIG_ORIG_CURR_CD THEN (TDS.WRITTEN_PREMIUM_USD * PA.dROE) ELSE TDS.WRITTEN_PREMIUM_ORIG END,
PLCY_WRITTEN_NET_PREMIUM_ORIG=CASE WHEN TDS.PLCY_ORIG_CURR_CD <> TDS.ORIG_ORIG_CURR_CD THEN (TDS.WRITTEN_NET_PREMIUM_USD * PA.dROE) ELSE TDS.WRITTEN_NET_PREMIUM_ORIG END,
PLCY_WRITTEN_PREMIUM_ORIG_CENTPERCENT=CASE WHEN TDS.PLCY_ORIG_CURR_CD <> TDS.ORIG_ORIG_CURR_CD THEN (TDS.WRITTEN_PREMIUM_USD_CENTPERCENT * PA.dROE) ELSE TDS.WRITTEN_PREMIUM_ORIG_CENTPERCENT END,
PLCY_WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT=CASE WHEN TDS.PLCY_ORIG_CURR_CD <> TDS.ORIG_ORIG_CURR_CD THEN (TDS.WRITTEN_NET_PREMIUM_USD_CENTPERCENT/TDS.FINANCIALS_BOOKED_EXCHANGE_RATE) * PA.dROE ELSE TDS.WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT END
FROM EDW_Staging.dbo.STG_CBE_Written_Premium_LLYDS TDS
JOIN SRC_LLOYDS_DB.dbo.PolicyActivity PA
ON PA.lPolicyActivityKey=TDS.lPolicyActivityKey
WHERE WRITTEN_NET_PREMIUM_ORIG <> 0

/***************************
UPDATE PLCY_EFF_EXCHANGE_RATE
***************************/

UPDATE TDS
SET PLCY_EFF_EXCHANGE_RATE=case when TOT_WRITTEN_PREMIUM_USD = 0 then 0 else TOT_PLCY_WRITTEN_PREMIUM_ORIG/TOT_WRITTEN_PREMIUM_USD end
FROM EDW_Staging.dbo.STG_CBE_Written_Premium_LLYDS TDS
JOIN
	(	SELECT lOriginalPolicySectionKey,SUM(PLCY_WRITTEN_PREMIUM_ORIG) AS TOT_PLCY_WRITTEN_PREMIUM_ORIG,SUM(WRITTEN_PREMIUM_USD) AS TOT_WRITTEN_PREMIUM_USD
		FROM EDW_Staging.dbo.STG_CBE_Written_Premium_LLYDS
		GROUP BY lOriginalPolicySectionKey
	)TDSPLCY
ON TDS.lOriginalPolicySectionKey=TDSPLCY.lOriginalPolicySectionKey
WHERE TDSPLCY.TOT_PLCY_WRITTEN_PREMIUM_ORIG <> 0	




/***************************
Update from policysigning
ACTL_SGN_LN_PCT,ACTL_SGN_ORDER_PCT


UPDATE TDS
SET ACTL_SGN_LN_PCT=ISNULL(dSignedLine,0),							
ACTL_SGN_ORDER_PCT=ISNULL(dSignedOrder,0),
SGN_LN_PCT= CASE TDS.SGN_LN_PCT WHEN 0 THEN (dSignedLine*dSignedOrder)/100 ELSE TDS.SGN_LN_PCT END 	
FROM 
EDW_Staging.dbo.STG_CBE_Written_Premium_LLYDS TDS
JOIN SRC_LLOYDS_DB.dbo.PolicySigningLinked PSL
ON PSL.lOriginalPolicySectionKey=TDS.lOriginalPolicySectionKey 

****************************/





/***********************************

Manual fix till Dan takes care of this
select lpolicysectionkey,lOriginalPolicySectionKey from SRC_LLOYDS_DB.dbo.PolicySection where sSectionReference='P00014Z10AA'
select * from EDW_Staging.dbo.STG_CBE_Written_Premium_LLYDS
where lOriginalPolicySectionKey=14



DELETE FROM EDW_Staging.dbo.STG_CBE_Written_Premium_LLYDS
WHERE lOriginalPolicySectionKey=14 and REV_CD_CD='LR19'

UPDATE EDW_Staging.dbo.STG_CBE_Written_Premium_LLYDS
SET REV_CD_PCT=3.00
WHERE lOriginalPolicySectionKey=14

UPDATE EDW_Staging.dbo.STG_CBE_Written_Premium_LLYDS
SET WRITTEN_NET_PREMIUM_ORIG=WRITTEN_PREMIUM_ORIG*(1-(REV_CD_PCT/100)),
WRITTEN_NET_PREMIUM_USD=WRITTEN_PREMIUM_USD*(1-(REV_CD_PCT/100)),
WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT=WRITTEN_PREMIUM_ORIG_CENTPERCENT*(1-(REV_CD_PCT/100)),
WRITTEN_NET_PREMIUM_USD_CENTPERCENT=WRITTEN_PREMIUM_USD_CENTPERCENT*(1-(REV_CD_PCT/100)),
PLCY_WRITTEN_NET_PREMIUM_ORIG=PLCY_WRITTEN_PREMIUM_ORIG*(1-(REV_CD_PCT/100))
WHERE lOriginalPolicySectionKey=14
AND REV_CD_CD='PRM'


/***************************
USD Net
***************************/

UPDATE EDW_Staging.dbo.STG_CBE_Written_Premium_LLYDS
SET WRITTEN_NET_PREMIUM_USD=WRITTEN_PREMIUM_USD*(1-(REV_CD_PCT/100)),
WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT=WRITTEN_PREMIUM_ORIG_CENTPERCENT*(1-(REV_CD_PCT/100)),
PLCY_WRITTEN_NET_PREMIUM_ORIG=PLCY_WRITTEN_PREMIUM_ORIG*(1-(REV_CD_PCT/100))
WHERE lOriginalPolicySectionKey=14
AND REV_CD_CD='PRM'

***********************************/



SET @vsSQL=

'

INSERT INTO EDW_PREPROD.WHSUSR.RS_WRITTEN_PREMIUM
(
	DIRECT_MSTR_PLCY_OID
	,ORIG_ORIG_CURR_OID
	,WRITTEN_PREMIUM_UPDATE_DA
	,TRANSACTION_REFERENCE
	,AUDIT_NBR
	,TRANSACTION_DATE
	,CovEndNum
	,FINANCIALS_EXCHANGE_RATE
	,FINANCIALS_BOOKED_EXCHANGE_RATE	
	,WRITTEN_PREMIUM_ORIG
	,WRITTEN_PREMIUM_USD
	,WRITTEN_NET_PREMIUM_ORIG
	,WRITTEN_NET_PREMIUM_USD
	,WRITTEN_PREMIUM_ORIG_CENTPERCENT
	,WRITTEN_PREMIUM_USD_CENTPERCENT
	,WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT
	,WRITTEN_NET_PREMIUM_USD_CENTPERCENT
	,REV_CD_OID
	,REV_CD_PCT
	,WRTN_LN_PCT
	,EST_LN_PCT
	,EST_SNG_PCT
	,SGN_LN_PCT
	,ACTL_SGN_LN_PCT
	,ACTL_SGN_ORDER_PCT
---PLCY LEVEL
	,PLCY_ORIG_CURR_CD
	,PLCY_EFF_EXCHANGE_RATE
	,PLCY_WRITTEN_PREMIUM_ORIG
	,PLCY_WRITTEN_NET_PREMIUM_ORIG
	,PLCY_WRITTEN_PREMIUM_ORIG_CENTPERCENT
	,PLCY_WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT
	,COMBINED_RATIO
	
	
)

SELECT 
DIRECT_MSTR_PLCY_OID						= TDS.DIRECT_MSTR_PLCY,
ORIG_ORIG_CURR_OID							= vmoc.BE_ID,
WRITTEN_PREMIUM_UPDATE_DA					= mt_ato.DAY_,
TRANSACTION_REFERENCE						= TDS.TRANSACTION_REFERENCE,
AUDIT_NBR									= CAST(TDS.TRANSACTION_REFERENCE AS NUMERIC(20,0)),
TRANSACTION_DATE							= TDS.TRANSACTION_DATE,
CovEndNum									= TDS.CovEndNum,
FINANCIALS_EXCHANGE_RATE					= TDS.FINANCIALS_EXCHANGE_RATE,
FINANCIALS_BOOKED_EXCHANGE_RATE				= TDS.FINANCIALS_BOOKED_EXCHANGE_RATE,
WRITTEN_PREMIUM_ORIG						= TDS.WRITTEN_PREMIUM_ORIG,
WRITTEN_PREMIUM_USD							= TDS.WRITTEN_PREMIUM_USD,
WRITTEN_NET_PREMIUM_ORIG					= TDS.WRITTEN_NET_PREMIUM_ORIG,
WRITTEN_NET_PREMIUM_USD						= TDS.WRITTEN_NET_PREMIUM_USD,
WRITTEN_PREMIUM_ORIG_CENTPERCENT			= TDS.WRITTEN_PREMIUM_ORIG_CENTPERCENT,
WRITTEN_PREMIUM_USD_CENTPERCENT				= TDS.WRITTEN_PREMIUM_USD_CENTPERCENT,
WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT		= TDS.WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT,
WRITTEN_NET_PREMIUM_USD_CENTPERCENT			= TDS.WRITTEN_NET_PREMIUM_USD_CENTPERCENT,
REV_CD_OID									= rev_cd.BE_ID,
REV_CD_PCT									= TDS.REV_CD_PCT,
WRTN_LN_PCT									= TDS.WRTN_LN_PCT,
EST_LN_PCT									= TDS.EST_LN_PCT,
EST_SNG_PCT									= TDS.EST_SNG_PCT,
SGN_LN_PCT									= TDS.SGN_LN_PCT,
ACTL_SGN_LN_PCT								= TDS.ACTL_SGN_LN_PCT,
ACTL_SGN_ORDER_PCT							= TDS.ACTL_SGN_ORDER_PCT,

---PLCY LEVEL
PLCY_ORIG_CURR_CD							= TDS.PLCY_ORIG_CURR_CD,
PLCY_EFF_EXCHANGE_RATE						= TDS.PLCY_EFF_EXCHANGE_RATE,
PLCY_WRITTEN_PREMIUM_ORIG					= TDS.PLCY_WRITTEN_PREMIUM_ORIG,
PLCY_WRITTEN_NET_PREMIUM_ORIG				= TDS.PLCY_WRITTEN_NET_PREMIUM_ORIG,
PLCY_WRITTEN_PREMIUM_ORIG_CENTPERCENT		= TDS.PLCY_WRITTEN_PREMIUM_ORIG_CENTPERCENT,
PLCY_WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT	= TDS.PLCY_WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT			

, COMBINED_RATIO							= TDS.COMBINED_RATIO

FROM EDW_Staging.dbo.STG_CBE_Written_Premium_LLYDS TDS
INNER JOIN EDW_PREPROD.dbo.vw_MAP_ORIGINAL_CURRENCY vmoc
ON TDS.ORIG_ORIG_CURR_CD = vmoc.ISO_CODE COLLATE DATABASE_DEFAULT
JOIN EDW_PREPROD.dbo.map_time mt_ato 
ON TDS.WRITTEN_PREMIUM_UPDATE_DA_CD collate database_default = mt_ato.DAY_CODE
JOIN EDW_PREPROD.dbo.ATT_REV_CD rev_cd 
ON TDS.REV_CD_CD collate database_default=rev_cd.REV_CD_CD AND  rev_cd.END_DATE=''12/31/9999''
'

EXEC (@vsSQL)
--PRINT @vsSQL

/*Gather info for etl_controller*/
			
        SET @v_rows_processed = ROWCOUNT_BIG()
        SET @v_last_processed_event_id = SCOPE_IDENTITY()
        SET @v_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                         @v_max_event_id)

		/*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
           @pn_rows_processed = @v_rows_processed,
           @pdt_data_datetime = @v_data_datetime,
           @pdt_process_start_datetime = @v_process_start_datetime,
           @pdt_process_end_datetime = @v_process_end_datetime,
           @pn_error_number = @v_error, @ps_comment = NULL,
           @pn_max_processed_event_id = @v_max_event_id						
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @v_process_end_datetime = CURRENT_TIMESTAMP

        SET @v_user_message = 'Error: Loading LOOKUP_LLOYDS_OPENBOX from tbl_staging_lookup_lloyds_genius between '
            + CAST(@v_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@v_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_data_datetime = @v_data_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error, @ps_comment = @v_user_message,
            @pn_max_processed_event_id = @v_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
            @object_name = @v_object_name, @user_message = @v_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @v_user_message = ERROR_MESSAGE() ;
        SET @v_error_severity = ERROR_SEVERITY() ;
        SET @v_error_state = ERROR_STATE() ;

        RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

    END CATCH	

SET NOCOUNT OFF

END

