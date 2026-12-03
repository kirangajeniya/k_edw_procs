-- Database: EDW_Staging
-- Schema: Procede
-- Procedure: get_inward_bridge


CREATE PROCEDURE procede.get_inward_bridge

AS 

/*  
 * Name:		rpt.get_recent_errors  
 * Author:		Neil Reilly	  
 * Date:		2012-09-04
 * Description: Returns the errors logged in the last 1 hour
 * Revision:	
 * ****************************************************************************************************************/  

    BEGIN  
        SET NOCOUNT ON  
        SET XACT_ABORT ON  
  
/*Template variables:*/  

        DECLARE @vs_data_latency VARCHAR(500)  
        DECLARE @vs_object_name VARCHAR(75)  
        DECLARE @vs_user_message VARCHAR(8000)  
  
        DECLARE @vn_error INT  
        DECLARE @vn_error_severity INT  
        DECLARE @vn_error_state INT  
  
/*Sproc Logging*/  
        DECLARE @vdt_start_datetime DATETIME   
        DECLARE @vdt_end_datetime DATETIME   
        DECLARE @vn_proc_ID INT  
        DECLARE @vn_rows_processed INT  
        DECLARE @vs_param_string VARCHAR(MAX)  
        DECLARE @vx_param_XML XML 
         
/*Template variables END*/  
  
        SET @vs_object_name = 'procede.get_inward_bridge'  
  
        SET @vdt_start_datetime = GETDATE()  
        SET @vn_proc_ID = @@PROCID   
        SET @vn_error = 0  
        SET @vn_rows_processed = 0   
        SET @vs_data_latency = OBJECT_NAME(@@PROCID)  
  
  
        SET @vs_param_string = '<parameters>'
            + '</parameters>'  
  
 /*Put your code here*/  
     
select ATT_AFF.MSTR_PLCY_NBR MasterPolicyNumber,Convert(Varchar(24),ATT_AFF.PLCY_NBR) AffiliatePolicyNumber,MPD.INSRD_CD MasterInsuredCode
               ,Convert(Varchar(5),LE_MAP.ProcedeLegalEntityCode + REPLICATE(' ',5 - LEN(Replace(LE_MAP.ProcedeLegalEntityCode,' ','-')))) ProcedeLegalEntityCode
                              ,ROW_NUMBER() OVER (PARTITION BY ATT_AFF.PLCY_NBR,ATT_AFF.MSTR_PLCY_NBR,MPD.INSRD_CD,MPD.PLCY_NBR,MPD.INCEPT__1 ORDER BY MPD.LAST_UPDT_DT Asc) as RowNumb                   
 INTO #temp
                              FROM 
                                   EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW ATT_AFF
                                        Inner Join EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_MAST
                                             on ATT_MAST.PLCY_NBR = ATT_AFF.MSTR_PLCY_NBR
                                        Inner Join EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
                                             on MPD.MSTR_PLCY_CD = ATT_MAST.MSTR_PLCY_CD
                                        INNER Join DM_DATASTANDARD.Procede.LegalEntityMap LE_MAP
                                             on LE_MAP.LegalEntityCode = MPD.INSRD_CD Collate SQL_Latin1_General_CP1_CI_AS
                                        where LE_MAP.Active = 1 
          

Select Distinct Inward_Risk_ID 
INTO #temp2
From Procede.ARCH_InwardPremiumData ARCHTRAN
                     Inner Join Procede.InwardBridge_Control IWB on IWB.RunNumber = ARCHTRAN.RunSequenceNumber
        Where IWB.BridgeType_ID=2 -- Only Premium
          And IWB.EDWDataEndDate < '01-Nov-2012' And Transaction_Source='DRAGON'
      
SELECT 
     STG.Inward_Risk_ID,[ControlID]
     ,Convert(Varchar(50),Business_Object_ID + REPLICATE(' ',50 - LEN(Replace(Business_Object_ID,' ','-')))) F_Business_Object_ID
    ,Convert(Varchar(6),Inward_Risk_Corp_Paper + REPLICATE(' ',6 - LEN(Replace(Inward_Risk_Corp_Paper,' ','-')))) F_Inward_Risk_Corp_Paper
    ,Convert(Varchar(24),STG.Inward_Risk_ID + REPLICATE(' ',24 - LEN(Replace(STG.Inward_Risk_ID,' ','-')))) F_Inward_Risk_ID
    ,Convert(Varchar(4),(REPLICATE('0',4 - LEN(Replace(Inward_Risk_Year,' ','-'))) + Convert(Varchar(4),Inward_Risk_Year))) F_Inward_Risk_Year
    ,Convert(Varchar(8),(REPLICATE('0',8 - LEN(Replace(Inward_Risk_Effective_Date,' ','-'))) + Convert(Varchar(8),Inward_Risk_Effective_Date))) F_Inward_Risk_Effective_Date
    ,Convert(Varchar(6),(REPLICATE('0',6 - LEN(Replace(Inward_Risk_Effective_Time,' ','-'))) + Convert(Varchar(6),Inward_Risk_Effective_Time))) F_Inward_Risk_Effective_Time
    ,Convert(Varchar(6),Product_Line + REPLICATE(' ',6 - LEN(Replace(Product_Line,' ','-')))) F_Product_Line
    ,Convert(Varchar(6),isNull(Coverage_Line,'') + REPLICATE(' ',6 - LEN(Replace(isNull(Coverage_Line,''),' ','-')))) F_Coverage_Line
    ,Convert(Varchar(6),isNull(Coverage_Sub_Line,'') + REPLICATE(' ',6 - LEN(Replace(isNull(Coverage_Sub_Line,''),' ','-')))) F_Coverage_Sub_Line
    ,Convert(Varchar(4),(REPLICATE('0',4 - LEN(Replace(Booking_Period_Year,' ','-'))) + Convert(Varchar(4),Booking_Period_Year))) F_Booking_Period_Year
    ,Convert(Varchar(2),(REPLICATE('0',2 - LEN(Replace(Booking_Period_Period,' ','-'))) + Convert(Varchar(2),Booking_Period_Period))) F_Booking_Period_Period
    ,Convert(Varchar(8),(REPLICATE('0',8 - LEN(Replace(Direct_Entry_Date,' ','-'))) + Convert(Varchar(8),Direct_Entry_Date))) F_Direct_Entry_Date
    ,Convert(Varchar(6),(REPLICATE('0',6 - LEN(Replace(Direct_Entry_Time,' ','-'))) + Convert(Varchar(6),Direct_Entry_Time))) F_Direct_Entry_Time
    ,Convert(Varchar(6),Transaction_Code + REPLICATE(' ',6 - LEN(Replace(Transaction_Code,' ','-')))) F_Transaction_Code
    ,Convert(Varchar(20),
          Case
               When Amount < 0 Then
                    '-' + (REPLICATE('0',19 - LEN(Replace(Amount * -1,' ','-'))) + Convert(Varchar(19),Amount * -1))
               Else
                    '+' + (REPLICATE('0',19 - LEN(Replace(Amount,' ','-'))) + Convert(Varchar(19),Amount))
          End) F_Amount
    --,(REPLICATE('0',20 - LEN(Replace(Amount,' ','-'))) + Convert(Varchar(20),Amount)) F_Amount
    ,Convert(Varchar(3),Currency_Code + REPLICATE(' ',3 - LEN(Replace(Currency_Code,' ','-')))) F_Currency_Code
    ,Convert(Varchar(8),(REPLICATE('0',8 - LEN(Replace(Accounting_Period_StartDate,' ','-'))) + Convert(Varchar(8),Accounting_Period_StartDate))) F_Accounting_Period_StartDate
    ,Convert(Varchar(6),(REPLICATE('0',6 - LEN(Replace(Accounting_Period_StartTime,' ','-'))) + Convert(Varchar(6),Accounting_Period_StartTime))) F_Accounting_Period_StartTime
    ,Convert(Varchar(8),(REPLICATE('0',8 - LEN(Replace(Accounting_Period_EndDate,' ','-'))) + Convert(Varchar(8),Accounting_Period_EndDate))) F_Accounting_Period_EndDate
    ,Convert(Varchar(6),(REPLICATE('0',6 - LEN(Replace(Accounting_Period_EndTime,' ','-'))) + Convert(Varchar(6),Accounting_Period_EndTime))) F_Accounting_Period_EndTime
    ,Convert(Varchar(6),UPPER(Transaction_Source) + REPLICATE(' ',6 - LEN(Replace(Transaction_Source,' ','-')))) F_Transaction_Source
   ,Convert(Varchar(5),UPPER(Risk_Location_State_Code) + REPLICATE(' ',5 - LEN(Replace(Risk_Location_State_Code,' ','-')))) F_Risk_Location
    ,Convert(Varchar(5),UPPER(UDF_2_Layer_No) + REPLICATE(' ',5 - LEN(Replace(UDF_2_Layer_No,' ','-')))) F_UDF_2_Layer_No
--    ,Convert(Varchar(18),(REPLICATE('0',16 - LEN(Pass_Thru_Code)) + Convert(Varchar(16),Pass_Thru_Code)) + '00') F_Pass_Thru_Code
-- ,Convert(Varchar(18),(REPLICATE('0',16 - LEN(Replace(isNull(Pass_Thru_Code,' '),'.',''))) + Convert(Varchar(16),Replace(isNull(Pass_Thru_Code,' '),'.',''))) + '00')  F_Pass_Thru_Code
,Convert(Varchar(10),UPPER(UDF_21_TransactionID) + REPLICATE(' ',10 - LEN(Replace(UDF_21_TransactionID,' ','-')))) F_UDF_21_TransactionID
      ,Convert(Varchar(5),
          Case
          When UDF_6_Treaty_Alloc IS NULL Then   REPLICATE(' ',5)
          Else UDF_6_Treaty_Alloc + REPLICATE(' ',5 - LEN(UDF_6_Treaty_Alloc))
       End) F_UDF_6_Treaty_Alloc
    ,Convert(Varchar(5),UPPER(UDF_12_ConstructionInd) + REPLICATE(' ',5 - LEN(Replace(UDF_12_ConstructionInd,' ','-')))) F_UDF_12_ConstructionInd
,Convert(Varchar(18),(REPLICATE('0',18 - LEN(Replace(isNull(Inward_Risk_Limit_Amount,'0'),'.',''))) + Convert(Varchar(18),Replace(isNull(Inward_Risk_Limit_Amount,'0'),'.',''))))  F_Inward_Risk_Limit_Amount
      ,Convert(Varchar(5),
          Case
          When UDF_8_ReInsuranceDesig IS NULL Then   REPLICATE(' ',5)
          Else UDF_8_ReInsuranceDesig + REPLICATE(' ',5 - LEN(UDF_8_ReInsuranceDesig))
       End) F_UDF_8_ReInsuranceDesig
      ,Convert(Varchar(5),
          Case
          When UDF_9_ReInsuranceDesig2 IS NULL Then   REPLICATE(' ',5)
          Else UDF_9_ReInsuranceDesig2 + REPLICATE(' ',5 - LEN(UDF_9_ReInsuranceDesig2))
       End) F_UDF_9_ReInsuranceDesig2
    ,Convert(Varchar(5),UPPER(UDF_1_Financial_Type) + REPLICATE(' ',5 - LEN(Replace(UDF_1_Financial_Type,' ','-')))) F_UDF_1_Financial_Type
,Convert(Varchar(10),isNull(Transaction_Source,'') + REPLICATE(' ',10 - LEN(Replace(isNull(Transaction_Source,''),' ','-')))) F_UDF_20_Transaction_Source
--New Columns Added after DRAGON GO LIVE
,Convert(Varchar(6),CASE WHEN SQ.Inward_Risk_ID IS NOT NULL THEN REPLICATE(' ',6) ELSE isNull(Profit_Center_Code,'') + REPLICATE(' ',6 - LEN(Replace(isNull(Profit_Center_Code,''),' ','-'))) END) F_ProfitCenter
,Convert(Varchar(5),CASE WHEN SQ.Inward_Risk_ID IS NOT NULL THEN REPLICATE(' ',5) ELSE Currency_Code + REPLICATE(' ',5 - LEN(Replace(Currency_Code,' ','-'))) END) F_UDF10_CurrencyCode
,Convert(Varchar(5),isNull(UDF_15_Master_Indicator,'') + REPLICATE(' ',5 - LEN(Replace(isNull(UDF_15_Master_Indicator,''),' ','-')))) F_UDF_15_Master_Indicator
,Convert(Varchar(10),isNull(UDF_23_Affiliate_Branch,'') + REPLICATE(' ',10 - LEN(Replace(isNull(UDF_23_Affiliate_Branch,''),' ','-')))) F_UDF_23_Affiliate_Branch
,Convert(Varchar(5),
     isNull(
          CASE 
               When UDF_15_Master_Indicator ='A' THEN SQ_AFF.ProcedeLegalEntityCode
               Else STG.Inward_Risk_Corp_Paper
          END,'')
          + REPLICATE(' ',5 - LEN(Replace(isNull(
                    CASE 
                         When UDF_15_Master_Indicator ='A' THEN SQ_AFF.ProcedeLegalEntityCode
                         Else STG.Inward_Risk_Corp_Paper
                    END
          ,''),' ','-')))
     ) F_UDF_11_AFF_Master_Crop_Paper
,Convert(Varchar(10),isNull(UDF_24_Program_Indicator,'') + REPLICATE(' ',10 - LEN(Replace(isNull(UDF_24_Program_Indicator,''),' ','-')))) F_UDF_24_Program_Indicator
,Convert(Varchar(5),isNull(UDF_13_Other_Indicator,'') + REPLICATE(' ',5 - LEN(Replace(isNull(UDF_13_Other_Indicator,''),' ','-')))) F_UDF_13_Other_Indicator
FROM [Procede].[STG_InwardPremiumData] STG
     Left Outer Join  #temp2 SQ

          on SQ.Inward_Risk_ID = STG.Inward_Risk_ID
     Left Outer Join #temp SQ_AFF
            
               on SQ_AFF.AffiliatePolicyNumber = STG.Inward_Risk_ID Collate SQL_Latin1_General_CP1_CI_AS
Where isNULL(SQ_AFF.RowNumb,1) = 1

		
 /*Sproc Logging*/  
        SET @vn_rows_processed = @@ROWCOUNT  
        SET @vdt_end_datetime = GETDATE()  
  
        EXEC ETL.rpt.log_sproc_call @vn_proc_ID, @vdt_start_datetime, @vdt_end_datetime,
            @vn_rows_processed, @vn_error, @vx_param_XML , '', @vs_object_name
    END
