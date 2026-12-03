-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_TPA_Lossess_AT_100007_v6


--Exec [dbo].[usp_TPA_Lossess_AT_100007_v6] @Period  = '2017009'


CREATE  PROCEDURE  [dbo].[usp_TPA_Lossess_AT_100007_v6] @Period VARCHAR(7) AS 
BEGIN TRY
--                      Storage area for error messages
                           DECLARE @vsPrintMessage varchar(255)
--declare @Period VARCHAR(7)
--                                Get rid of performance killing displays
                           SET           nocount ON

--set @Period  = '2018001'

---------------------------------------------------------------Account code 50151 ALAE DEF Paid ---------------------------------------------------------------------------------------------

DELETE from SubLedger_V6 
where AccountingTreatmentID = 100007
AND Period = @Period 

Insert into dbo.SubLedger_V6
(AccountingTreatmentID,Period,AccountCode,TransactionDate,AMOUNT,OTHERAMOUNT,DebitCredit,CONVERSIONCODE,ConversionRate,JournalType,JournalSource,TransactionReference,Description,
LegalEntity,L_01,L_02,L_03,L_04,L_05,L_06,L_07,L_08,L_09,L_10,SubjectToPooling,SubjectToICP,SubjectToICPAssumption,DueDate,DateAdded,CATA_LOB,SourceSystem,Policy_Number,PaymentMethod,ICPPercentage,CommissionICPPercent,FETICPPercent
,ReportingAmount_3,ReportingAmount_4,GeneralDesc,GD8,GD9)

       SELECT AT_Admin.AccountingTreatmentID,
              @Period  Period ,
              AccountCode ,
			   Convert(VARCHAR(4),Year(RDC.accounting_period_date))  +  right('0'+CONVERT(VARCHAR(4),Month(RDC.accounting_period_date)),2)    + right('0'+CONVERT(VARCHAR(4),Day(RDC.accounting_period_date)),2) as TransactionDate,

                                                       CAST(RDC.CLM_DEF_PD_USD   +  RDC.CLM_ALAE_PD_USD + RDC.CLM_EXP_PD_USD +RDC.CLM_LEG_PD_USD +RDC.CLM_LIT_PD_USD AS DECIMAL(15,3)) AS AMOUNT,
                                                       CAST(RDC.CLM_DEF_PD_ORIG   +  RDC.CLM_ALAE_PD_ORIG +RDC.CLM_EXP_PD_ORIG +RDC.CLM_LEG_PD_ORIG + RDC.CLM_LIT_PD_ORIG AS DECIMAL(15,3)) AS OTHERAMOUNT,
              '' as DebitCredit,
              UPPER(ORGCUR.ORIG_CURR_CD) AS CONVERSIONCODE,
              Null as ConversionRate,
              AT_Admin.JournalType,
--            AT_Admin.JournalSource,
              'LOSSM' JournalSource, 
              AT_Admin.TransactionReference,
--              AT_Admin.Description,
			'Losses Paid-TPA-' + CLAIMSTPADESC  as Description,
                           IsNULL(RDC.MBU,'') as LegalEntity,
                           IsNULL(RDC.L01,'')   as L01,
                           IsNULL(RDC.L02,'')   as L02,
                           IsNULL(RDC.L03,'')   as L03,
                           IsNULL(RDC.L04,'')   as L04,
                           IsNULL(RDC.L05,'')   as L05,
                           IsNULL(RDC.L06,'')   as L06,
                           IsNULL(RDC.L07,'')   as L07,
                           IsNULL(RDC.L08,'')   as L08,
                           IsNULL(RDC.L09,'')   as L09,
                           IsNULL(RDC.L10,'')   as L10,
              0 as SubjectToPooling      ,
              0 as SubjectToICP    ,
              0 as SubjectToICPAssumption,
              Null as DueDate,
              Getdate() as DateAdded,
              Null as CATA_LOB,
              'IVOS' as SourceSystem,
              Null as Policy_Number,
              'TPA Payment' as PaymentMethod,
              0.0000 as ICPPercentage,
              0.0000 as CommissionICPPercentage,
              0.0000 as FETICPPercentage,
              CAST(((RDC.CLM_DEF_PD_ORIG   +  RDC.CLM_ALAE_PD_ORIG +RDC.CLM_EXP_PD_ORIG +RDC.CLM_LEG_PD_ORIG + RDC.CLM_LIT_PD_ORIG) * RPTCURR1) AS DECIMAL(15,3)) as RPTCURR1,
              CAST(((RDC.CLM_DEF_PD_ORIG   +  RDC.CLM_ALAE_PD_ORIG +RDC.CLM_EXP_PD_ORIG +RDC.CLM_LEG_PD_ORIG + RDC.CLM_LIT_PD_ORIG)  * RPTCURR2) AS DECIMAL(15,3)) as RPTCURR2,
              'IVOS' GeneralDesc,
              Null as GD9,
              Null as GD8

              From                 
                     EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
              Inner Join           
                     EDW_PREPROD.dbo.MAP_CLM_EDW MCE
              on            
                     MPD.BE_ID = MCE.MSTR_PLCY_PARENT
              Left Outer Join 
                     EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RDC
              on            
                     RDC.CLM_SECT_OID = MCE.BE_ID             
              left   Join Accounting.admin.payment_methods PM
                                     ON PM.description = RDC.PAYMENTMETHOD  Collate Database_Default
              --Inner Join         
              --     EDW_PREPROD.dbo.MAP_TIME MT       
              --ON          
              --     MT.BE_ID = RDC.POSTING_DAY__OID
              Left Outer Join 
                     EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR
              on            
                     ORGCUR.BE_ID = RDC.ORIG_ORIG_CURR_OID    
       
              --AWW Logic Tables
                     Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_EDW AP
                           ON MPD.PLCY_NBR = AP.PLCY_NBR                          
                     Left Outer Join DM_DataStandard.SunGL.BusinessTypeMap BTM
                           on BTM.EdwBusinessTypeCode = AP.US_BUSINESS_TYPE Collate Latin1_General_CI_AI
                     Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE
                           on APAE.PLCY_NBR = AP.PLCY_NBR Collate Latin1_General_CI_AI                               

              Inner join 
              (select DISTINCT 1 as CartRow, 
                                  acct.AccountingTreatmentID, 
                                  cont.AccountCode, 
                                  cont.CreditDebit, 
                                  cont.ContraCreditDebit, 
                                  cont.Multiplier,
                                  Description,
                                  --L1 ,
                                  cust.LegalEntity, 
                                  ltrim(rtrim(upper(cust.SourceSystem))) ClaimsSource, 
                                  cust.JournalType, 
                                  cust.JournalSource, 
                                  cust.TransactionReference
                     From 
                           admin.AccountingTreatmentCustomizations_V6 cust                             -- This table controls any Legal Entity specfic customizations       
                           INNER JOIN admin.AccountingTreatment_V6 acct                                                           -- Primary Table that describes an Accounting Treatment
                                  ON acct.AccountingTreatmentID = cust.AccountingTreatmentID
                           INNER JOIN admin.AccountingTreatmentControl_v6 cont                                             -- This is the master control table for Accounting Treatments, has multiple entires for each Accounting Treatment
                                  ON acct.AccountingTreatmentID = cont.AccountingTreatmentID
                           INNER JOIN DM_DataStandard.[SunGL].[LegalEntityBranchMap] legal      
                           ON     cust.LegalEntity = MBU
              where 
                     acct.Treatment ='TPA Claim Losses'   -- This makes sure we are running the Premium Booking Accounting Treatment
              AND 
                     acct.SubjectArea = 'Claims'  
              and    
                     cont.Active = 1
              AND 
                     legal.Active = 1     
              AND
                 L1 not in ('DCS','DPR' ,'DCI' ,' DCT','AWL') -- Added AWL as we will Process SME (AWL) in Seperate Block
              AND cont.AccountCode ='50151'
              --AND cont.LegalEntity = '' -- Added so that we do not pick AWL rows f rom Control Table

              ) AT_Admin on
              AT_Admin.LegalEntity collate SQL_Latin1_General_CP1_CI_AS = RDC.MBU --collate SQL_Latin1_General_CP1_CI_AS  --default collation
              and AT_Admin.ClaimsSource = 'IVOS'

              WHERE   INSRD_CD IN ( 'AWAU', 'AWRE', 'CIC', 'CSIC', 'DNA', 'DSI', 'GAIC', 'NUIC', 'PRIC','VSIC' )
              and   Convert(VARCHAR(4),Year(RDC.accounting_period_date))  + '0' + right('0'+CONVERT(VARCHAR(4),Month(RDC.accounting_period_date)),2)   =   @Period--'01/01/2018' 
              and RDC.PAYMENTMETHOD  = 'TPA Payment'
              and RDC.CLM_DEF_PD_ORIG   +  RDC.CLM_ALAE_PD_ORIG +RDC.CLM_EXP_PD_ORIG +RDC.CLM_LEG_PD_ORIG + RDC.CLM_LIT_PD_ORIG <> 0
              /*
              WHERE
                           K2PERIOD_OF_TIME  <= ?
                     and 
                           K2PERIOD_OF_TIME  > ?

                     and 
                           RDC.CLM_TXN_HDR Like 'DCP%'
                     And 
                           RDC.CLM_TXN_HDR Not Like 'DCPRI%' -- Removes CLAIM CEDED PAYMENTS which are not required into Procede
                     And 
                           RDC.CLM_TXN_HDR Not Like 'DCPRR%' 
                     and 
                           isnull(RDC.CLM_ALAE_PD_USD,0) +  isnull(RDC.CLM_DEF_PD_USD,0) <> 0
                     And 
                           MCE.CLAIM_SOURCE = 'iVOS'
                     And 
                           MCE.CLM_MSTR_REF <> '-9999'
                    And 
                           MCE.CLM_SECT <> '$NOOID'
              And PM.PullToSL = 1
              and MPD.RISK_LOC_CTRY_NAME <>'CANADA' -- exclude canada data
              AND
                RDC.L01 not in ('DCS','DPR' ,'DCI' ,' DCT','ELO')
              */
--            ORDER BY MBU, CLAIM_SOURCE


-----------------------------------------------------------------Account code 50101 Paid Claims---------------------------------------------------------------------------------------------
Insert into dbo.SubLedger_V6
(AccountingTreatmentID,Period,AccountCode,TransactionDate,AMOUNT,OTHERAMOUNT,DebitCredit,CONVERSIONCODE,ConversionRate,JournalType,JournalSource,TransactionReference,Description,
LegalEntity,L_01,L_02,L_03,L_04,L_05,L_06,L_07,L_08,L_09,L_10,SubjectToPooling,SubjectToICP,SubjectToICPAssumption,DueDate,DateAdded,CATA_LOB,SourceSystem,Policy_Number,PaymentMethod,ICPPercentage,CommissionICPPercent,FETICPPercent
,ReportingAmount_3,ReportingAmount_4,GeneralDesc,GD8,GD9)

--Union all 
       SELECT AT_Admin.AccountingTreatmentID,
              @Period Period ,
              AccountCode ,
			   Convert(VARCHAR(4),Year(RDC.accounting_period_date))  +  right('0'+CONVERT(VARCHAR(4),Month(RDC.accounting_period_date)),2)    + right('0'+CONVERT(VARCHAR(4),Day(RDC.accounting_period_date)),2) as TransactionDate,

                                         CAST(RDC.CLM_IND_PD_USD   +  RDC.CLM_SAL_PD_USD + RDC.CLM_SUB_PD_USD  AS DECIMAL(15,3)) AS AMOUNT,
                                         CAST(RDC.CLM_IND_PD_ORIG   +  RDC.CLM_SAL_PD_ORIG + RDC.CLM_SUB_PD_ORIG  AS DECIMAL(15,3)) AS OTHERAMOUNT,
              '' as DebitCredit,
              UPPER(ORGCUR.ORIG_CURR_CD) AS CONVERSIONCODE,
              Null as ConversionRate,
              AT_Admin.JournalType,
--            AT_Admin.JournalSource,
              'LOSSM' JournalSource, 
              AT_Admin.TransactionReference,
--              AT_Admin.Description,
			'Losses Paid-TPA-' + CLAIMSTPADESC  as Description,
                           IsNULL(RDC.MBU,'') as LegalEntity,
                           IsNULL(RDC.L01,'')   as L01,
                           IsNULL(RDC.L02,'')   as L02,
                           IsNULL(RDC.L03,'')   as L03,
                           IsNULL(RDC.L04,'')   as L04,
                           IsNULL(RDC.L05,'')   as L05,
                           IsNULL(RDC.L06,'')   as L06,
                           IsNULL(RDC.L07,'')   as L07,
                           IsNULL(RDC.L08,'')   as L08,
                           IsNULL(RDC.L09,'')   as L09,
                           IsNULL(RDC.L10,'')   as L10,
              0 as SubjectToPooling      ,
              0 as SubjectToICP    ,
              0 as SubjectToICPAssumption,
              Null as DueDate,
              Getdate() as DateAdded,
              Null as CATA_LOB,
              'IVOS' as SourceSystem,
              Null as Policy_Number,
              'TPA Payment' as PaymentMethod,
              0.0000 as ICPPercentage,
              0.0000 as CommissionICPPercentage,
              0.0000 as FETICPPercentage,
              CAST(((RDC.CLM_IND_PD_ORIG   +  RDC.CLM_SAL_PD_ORIG + RDC.CLM_SUB_PD_ORIG) * RPTCURR1) AS DECIMAL(15,3)) as RPTCURR1,
              CAST(((RDC.CLM_IND_PD_ORIG   +  RDC.CLM_SAL_PD_ORIG + RDC.CLM_SUB_PD_ORIG)  * RPTCURR2) AS DECIMAL(15,3)) as RPTCURR2,
              'IVOS' GeneralDesc,
              Null as GD9,
              Null as GD8

              From                 
                     EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
              Inner Join           
                     EDW_PREPROD.dbo.MAP_CLM_EDW MCE
              on            
                     MPD.BE_ID = MCE.MSTR_PLCY_PARENT
              Left Outer Join 
                     EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RDC
              on            
                     RDC.CLM_SECT_OID = MCE.BE_ID             
              left   Join Accounting.admin.payment_methods PM
                                     ON PM.description = RDC.PAYMENTMETHOD  Collate Database_Default
              --Inner Join         
              --     EDW_PREPROD.dbo.MAP_TIME MT       
              --ON          
              --     MT.BE_ID = RDC.POSTING_DAY__OID
              Left Outer Join 
                     EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR
              on            
                     ORGCUR.BE_ID = RDC.ORIG_ORIG_CURR_OID    
       
              --AWW Logic Tables
                     Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_EDW AP
                           ON MPD.PLCY_NBR = AP.PLCY_NBR                          
                     Left Outer Join DM_DataStandard.SunGL.BusinessTypeMap BTM
                           on BTM.EdwBusinessTypeCode = AP.US_BUSINESS_TYPE Collate Latin1_General_CI_AI
                     Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE
                           on APAE.PLCY_NBR = AP.PLCY_NBR Collate Latin1_General_CI_AI                               

              Inner join 
              (select DISTINCT 1 as CartRow, 
                                  acct.AccountingTreatmentID, 
                                  cont.AccountCode, 
                                  cont.CreditDebit, 
                                  cont.ContraCreditDebit, 
                                  cont.Multiplier,
                                  Description,
                                  --L1 ,
                                  cust.LegalEntity, 
                                  ltrim(rtrim(upper(cust.SourceSystem))) ClaimsSource, 
                                  cust.JournalType, 
                                  cust.JournalSource, 
                                  cust.TransactionReference
                     From 
                           admin.AccountingTreatmentCustomizations_V6 cust                             -- This table controls any Legal Entity specfic customizations       
                           INNER JOIN admin.AccountingTreatment_V6 acct                                                           -- Primary Table that describes an Accounting Treatment
                                  ON acct.AccountingTreatmentID = cust.AccountingTreatmentID
                           INNER JOIN admin.AccountingTreatmentControl_v6 cont                                             -- This is the master control table for Accounting Treatments, has multiple entires for each Accounting Treatment
                                  ON acct.AccountingTreatmentID = cont.AccountingTreatmentID
                           INNER JOIN DM_DataStandard.[SunGL].[LegalEntityBranchMap] legal      
                           ON     cust.LegalEntity = MBU
              where 
                     acct.Treatment ='TPA Claim Losses'   -- This makes sure we are running the Premium Booking Accounting Treatment
              AND 
                     acct.SubjectArea = 'Claims'
              and    
                     cont.Active = 1
              AND 
                     legal.Active = 1     
              AND
                 L1 not in ('DCS','DPR' ,'DCI' ,' DCT','AWL') -- Added AWL as we will Process SME (AWL) in Seperate Block
              AND cont.AccountCode ='50101'
              --AND cont.LegalEntity = '' -- Added so that we do not pick AWL rows f rom Control Table

              ) AT_Admin on
              AT_Admin.LegalEntity collate SQL_Latin1_General_CP1_CI_AS = RDC.MBU --collate SQL_Latin1_General_CP1_CI_AS  --default collation
              and AT_Admin.ClaimsSource = 'IVOS'

              WHERE   INSRD_CD IN ( 'AWAU', 'AWRE', 'CIC', 'CSIC', 'DNA', 'DSI', 'GAIC', 'NUIC', 'PRIC' ,'VSIC')
              and   Convert(VARCHAR(4),Year(RDC.accounting_period_date))  + '0' + right('0'+CONVERT(VARCHAR(4),Month(RDC.accounting_period_date)),2)   =   @Period--'01/01/2018' 
              and RDC.PAYMENTMETHOD  = 'TPA Payment'
              and RDC.CLM_IND_PD_ORIG   +  RDC.CLM_SAL_PD_ORIG + RDC.CLM_SUB_PD_ORIG <> 0
              /*
              WHERE
                           K2PERIOD_OF_TIME  <= ?
                     and 
                           K2PERIOD_OF_TIME  > ?

                     and 
                           RDC.CLM_TXN_HDR Like 'DCP%'
                     And 
                           RDC.CLM_TXN_HDR Not Like 'DCPRI%' -- Removes CLAIM CEDED PAYMENTS which are not required into Procede
                     And 
                           RDC.CLM_TXN_HDR Not Like 'DCPRR%' 
                     and 
                           isnull(RDC.CLM_ALAE_PD_USD,0) +  isnull(RDC.CLM_DEF_PD_USD,0) <> 0
                     And 
                           MCE.CLAIM_SOURCE = 'iVOS'
                     And 
                            MCE.CLM_MSTR_REF <> '-9999'
                     And 
                           MCE.CLM_SECT <> '$NOOID'
              And PM.PullToSL = 1
              and MPD.RISK_LOC_CTRY_NAME <>'CANADA' -- exclude canada data
              AND
                RDC.L01 not in ('DCS','DPR' ,'DCI' ,' DCT','ELO')
              */
--            ORDER BY MBU, CLAIM_SOURCE
--union all

/**************************************************************************************************************************************************************************************************************************/
------------------------------------------------------------------------------Below Vendor Payment-----------------------------------------------------------------------------------------------------------------------
/**************************************************************************************************************************************************************************************************************************/

---------------------------------------------------------------Vendor Payment - Account code 50151 ALAE DEF Paid ---------------------------------------------------------------------------------------------

Insert into dbo.SubLedger_V6
(AccountingTreatmentID,Period,AccountCode,TransactionDate,AMOUNT,OTHERAMOUNT,DebitCredit,CONVERSIONCODE,ConversionRate,JournalType,JournalSource,TransactionReference,Description,
LegalEntity,L_01,L_02,L_03,L_04,L_05,L_06,L_07,L_08,L_09,L_10,SubjectToPooling,SubjectToICP,SubjectToICPAssumption,DueDate,DateAdded,CATA_LOB,SourceSystem,Policy_Number,PaymentMethod,ICPPercentage,CommissionICPPercent,FETICPPercent
,ReportingAmount_3,ReportingAmount_4,GeneralDesc,GD8,GD9)

       SELECT AT_Admin.AccountingTreatmentID,
              @Period  Period ,
--            PAY.PAYEE_CD AccountCode ,
              CASE WHEN RDC.MBU='UDN' then '16715'
                     WHEN RDC.MBU='USC' then '29225'
                     END  AccountCode ,
			   Convert(VARCHAR(4),Year(RDC.accounting_period_date))  +  right('0'+CONVERT(VARCHAR(4),Month(RDC.accounting_period_date)),2)    + right('0'+CONVERT(VARCHAR(4),Day(RDC.accounting_period_date)),2) as TransactionDate,

                                                       CAST(RDC.CLM_DEF_PD_USD   +  RDC.CLM_ALAE_PD_USD + RDC.CLM_EXP_PD_USD +RDC.CLM_LEG_PD_USD +RDC.CLM_LIT_PD_USD AS DECIMAL(15,3)) AS AMOUNT,
                                                       CAST(RDC.CLM_DEF_PD_ORIG   +  RDC.CLM_ALAE_PD_ORIG +RDC.CLM_EXP_PD_ORIG +RDC.CLM_LEG_PD_ORIG + RDC.CLM_LIT_PD_ORIG AS DECIMAL(15,3)) AS OTHERAMOUNT,
              '' as DebitCredit,
              UPPER(ORGCUR.ORIG_CURR_CD) AS CONVERSIONCODE,
              Null as ConversionRate,
              AT_Admin.JournalType,
--            AT_Admin.JournalSource,
              'LOSSM' JournalSource, 
              RDC.INVOICE_NUMBER TransactionReference ,  
                --AT_Admin.TransactionReference ,
--              AT_Admin.Description,
			'Losses Paid-TPA-' + CLAIMSTPADESC  as Description,
                           IsNULL(RDC.MBU,'') as LegalEntity,
                           IsNULL(RDC.L01,'')   as L01,
                           IsNULL(RDC.L02,'')   as L02,
                           IsNULL(RDC.L03,'')   as L03,
                           IsNULL(RDC.L04,'')   as L04,
                           IsNULL(RDC.L05,'')   as L05,
                           IsNULL(RDC.L06,'')   as L06,
                           IsNULL(RDC.L07,'')   as L07,
                           IsNULL(RDC.L08,'')   as L08,
                           IsNULL(RDC.L09,'')   as L09,
                           IsNULL(RDC.L10,'')   as L10,
              0 as SubjectToPooling      ,
              0 as SubjectToICP    ,
              0 as SubjectToICPAssumption,
              Null as DueDate,
              Getdate() as DateAdded,
              Null as CATA_LOB,
              'IVOS' as SourceSystem,
              Null as Policy_Number,
              'TPA Payment' as PaymentMethod,
              0.0000 as ICPPercentage,
              0.0000 as CommissionICPPercentage,
              0.0000 as FETICPPercentage,
              CAST(((RDC.CLM_DEF_PD_ORIG   +  RDC.CLM_ALAE_PD_ORIG +RDC.CLM_EXP_PD_ORIG +RDC.CLM_LEG_PD_ORIG + RDC.CLM_LIT_PD_ORIG) * RPTCURR1) AS DECIMAL(15,3)) as RPTCURR1,
              CAST(((RDC.CLM_DEF_PD_ORIG   +  RDC.CLM_ALAE_PD_ORIG +RDC.CLM_EXP_PD_ORIG +RDC.CLM_LEG_PD_ORIG + RDC.CLM_LIT_PD_ORIG)  * RPTCURR2) AS DECIMAL(15,3)) as RPTCURR2,
              'IVOS' GeneralDesc,
              Null as GD9,
              Null as GD8

              From                 
                     EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
              Inner Join           
                     EDW_PREPROD.dbo.MAP_CLM_EDW MCE
              on            
                     MPD.BE_ID = MCE.MSTR_PLCY_PARENT
              Left Outer Join 
                     EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RDC
              on            
                     RDC.CLM_SECT_OID = MCE.BE_ID             
              left   Join Accounting.admin.payment_methods PM
                                     ON PM.description = RDC.PAYMENTMETHOD  Collate Database_Default
              --Inner Join         
              --     EDW_PREPROD.dbo.MAP_TIME MT       
              --ON          
              --     MT.BE_ID = RDC.POSTING_DAY__OID
              Left Outer Join 
                     EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR
              on            
                     ORGCUR.BE_ID = RDC.ORIG_ORIG_CURR_OID    
       
              --AWW Logic Tables
                     Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_EDW AP
                           ON MPD.PLCY_NBR = AP.PLCY_NBR                          
                     Left Outer Join DM_DataStandard.SunGL.BusinessTypeMap BTM
                           on BTM.EdwBusinessTypeCode = AP.US_BUSINESS_TYPE Collate Latin1_General_CI_AI
                     Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE
                           on APAE.PLCY_NBR = AP.PLCY_NBR Collate Latin1_General_CI_AI                               

              Inner join 
              (select DISTINCT 1 as CartRow, 
                                  acct.AccountingTreatmentID, 
                                  cont.AccountCode, 
                                  cont.CreditDebit, 
                                  cont.ContraCreditDebit, 
                                  cont.Multiplier,
                                  Description,
                                  --L1 ,
                                  cust.LegalEntity, 
                                  ltrim(rtrim(upper(cust.SourceSystem))) ClaimsSource, 
                                  cust.JournalType, 
                                  cust.JournalSource, 
                                  cust.TransactionReference
                     From 
                           admin.AccountingTreatmentCustomizations_V6 cust                             -- This table controls any Legal Entity specfic customizations       
                           INNER JOIN admin.AccountingTreatment_V6 acct                                                           -- Primary Table that describes an Accounting Treatment
                                  ON acct.AccountingTreatmentID = cust.AccountingTreatmentID
                           INNER JOIN admin.AccountingTreatmentControl_v6 cont                                             -- This is the master control table for Accounting Treatments, has multiple entires for each Accounting Treatment
                                  ON acct.AccountingTreatmentID = cont.AccountingTreatmentID
                           INNER JOIN DM_DataStandard.[SunGL].[LegalEntityBranchMap] legal      
                           ON     cust.LegalEntity = MBU
              where 
                     acct.Treatment ='TPA Claim Losses'   -- This makes sure we are running the Premium Booking Accounting Treatment
             AND 
                     acct.SubjectArea = 'Claims'
              and    
                     cont.Active = 1
              AND 
                     legal.Active = 1     
              AND
                 L1 not in ('DCS','DPR' ,'DCI' ,' DCT','AWL') -- Added AWL as we will Process SME (AWL) in Seperate Block
              AND cont.AccountCode ='50151'
              --AND cont.LegalEntity = '' -- Added so that we do not pick AWL rows f rom Control Table

              ) AT_Admin on
              AT_Admin.LegalEntity collate SQL_Latin1_General_CP1_CI_AS = RDC.MBU --collate SQL_Latin1_General_CP1_CI_AS  --default collation
              and AT_Admin.ClaimsSource = 'IVOS'
/*
              INNER JOIN  (select distinct BE_ID as Payee_ID, 'CL' + Substring(PAY.PAYEE_CD,5,8)  as PAYEE_CD from   EDW_PREPROD.dbo.ATT_PAYEE PAY ) PAY
              ON PAY.Payee_ID = RDC.PAYEE_OID
*/
              WHERE   INSRD_CD IN ( 'AWAU', 'AWRE', 'CIC', 'CSIC', 'DNA', 'DSI', 'GAIC', 'NUIC', 'PRIC' , 'VSIC' )
              and   Convert(VARCHAR(4),Year(RDC.accounting_period_date))  + '0' + right('0'+CONVERT(VARCHAR(4),Month(RDC.accounting_period_date)),2)   =   @Period--'01/01/2018' 
              and RDC.PAYMENTMETHOD  = 'TPA Payment'
              and RDC.CLM_DEF_PD_ORIG   +  RDC.CLM_ALAE_PD_ORIG +RDC.CLM_EXP_PD_ORIG +RDC.CLM_LEG_PD_ORIG + RDC.CLM_LIT_PD_ORIG <> 0
              /*
              WHERE
                           K2PERIOD_OF_TIME  <= ?
                     and 
                           K2PERIOD_OF_TIME  > ?

                     and 
                           RDC.CLM_TXN_HDR Like 'DCP%'
                     And 
                           RDC.CLM_TXN_HDR Not Like 'DCPRI%' -- Removes CLAIM CEDED PAYMENTS which are not required into Procede
                     And 
                           RDC.CLM_TXN_HDR Not Like 'DCPRR%' 
                     and 
                           isnull(RDC.CLM_ALAE_PD_USD,0) +  isnull(RDC.CLM_DEF_PD_USD,0) <> 0
                     And 
                           MCE.CLAIM_SOURCE = 'iVOS'
                     And 
                           MCE.CLM_MSTR_REF <> '-9999'
                     And 
                           MCE.CLM_SECT <> '$NOOID'
              And PM.PullToSL = 1
              and MPD.RISK_LOC_CTRY_NAME <>'CANADA' -- exclude canada data
              AND
                RDC.L01 not in ('DCS','DPR' ,'DCI' ,' DCT','ELO')
              */
--            ORDER BY MBU, CLAIM_SOURCE

--union all
---------------------------------------------------------------Account code 50101 Paid Claims---------------------------------------------------------------------------------------------

Insert into dbo.SubLedger_V6
(AccountingTreatmentID,Period,AccountCode,TransactionDate,AMOUNT,OTHERAMOUNT,DebitCredit,CONVERSIONCODE,ConversionRate,JournalType,JournalSource,TransactionReference,Description,
LegalEntity,L_01,L_02,L_03,L_04,L_05,L_06,L_07,L_08,L_09,L_10,SubjectToPooling,SubjectToICP,SubjectToICPAssumption,DueDate,DateAdded,CATA_LOB,SourceSystem,Policy_Number,PaymentMethod,ICPPercentage,CommissionICPPercent,FETICPPercent
,ReportingAmount_3,ReportingAmount_4,GeneralDesc,GD8,GD9)

       SELECT AT_Admin.AccountingTreatmentID,
              @Period  Period ,
--            PAY.PAYEE_CD AccountCode ,
              CASE WHEN RDC.MBU='UDN' then '16715'
                     WHEN RDC.MBU='USC' then '29225'
                     END  AccountCode ,
			   Convert(VARCHAR(4),Year(RDC.accounting_period_date))  +  right('0'+CONVERT(VARCHAR(4),Month(RDC.accounting_period_date)),2)    + right('0'+CONVERT(VARCHAR(4),Day(RDC.accounting_period_date)),2) as TransactionDate,

                                         CAST(RDC.CLM_IND_PD_USD   +  RDC.CLM_SAL_PD_USD + RDC.CLM_SUB_PD_USD  AS DECIMAL(15,3))  AS AMOUNT,
                                         CAST(RDC.CLM_IND_PD_ORIG   +  RDC.CLM_SAL_PD_ORIG + RDC.CLM_SUB_PD_ORIG  AS DECIMAL(15,3)) AS OTHERAMOUNT,
              '' as DebitCredit,
              UPPER(ORGCUR.ORIG_CURR_CD) AS CONVERSIONCODE,
              Null as ConversionRate,
              AT_Admin.JournalType,
--            AT_Admin.JournalSource,
              'LOSSM' JournalSource, 
              RDC.INVOICE_NUMBER TransactionReference ,  
                --AT_Admin.TransactionReference ,
--              AT_Admin.Description,
			'Losses Paid-TPA-' + CLAIMSTPADESC  as Description,
                           IsNULL(RDC.MBU,'') as LegalEntity,
                           IsNULL(RDC.L01,'')   as L01,
                           IsNULL(RDC.L02,'')   as L02,
                           IsNULL(RDC.L03,'')   as L03,
                           IsNULL(RDC.L04,'')   as L04,
                           IsNULL(RDC.L05,'')   as L05,
                           IsNULL(RDC.L06,'')   as L06,
                           IsNULL(RDC.L07,'')   as L07,
                           IsNULL(RDC.L08,'')   as L08,
                           IsNULL(RDC.L09,'')   as L09,
                           IsNULL(RDC.L10,'')   as L10,
              0 as SubjectToPooling      ,
              0 as SubjectToICP    ,
              0 as SubjectToICPAssumption,
              Null as DueDate,
              Getdate() as DateAdded,
              Null as CATA_LOB,
              'IVOS' as SourceSystem,
              Null as Policy_Number,
              'TPA Payment' as PaymentMethod,
              0.0000 as ICPPercentage,
              0.0000 as CommissionICPPercentage,
              0.0000 as FETICPPercentage,
              CAST(((RDC.CLM_IND_PD_ORIG   +  RDC.CLM_SAL_PD_ORIG + RDC.CLM_SUB_PD_ORIG) * RPTCURR1) AS DECIMAL(15,3)) as RPTCURR1,
              CAST(((RDC.CLM_IND_PD_ORIG   +  RDC.CLM_SAL_PD_ORIG + RDC.CLM_SUB_PD_ORIG)  * RPTCURR2) AS DECIMAL(15,3)) as RPTCURR2,
              'IVOS' GeneralDesc,
              Null as GD9,
              Null as GD8
              
              From                 
                     EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
              Inner Join           
                     EDW_PREPROD.dbo.MAP_CLM_EDW MCE
              on            
                     MPD.BE_ID = MCE.MSTR_PLCY_PARENT
              Left Outer Join 
                     EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RDC
              on            
                     RDC.CLM_SECT_OID = MCE.BE_ID             
              left   Join Accounting.admin.payment_methods PM
                                     ON PM.description = RDC.PAYMENTMETHOD  Collate Database_Default
              --Inner Join         
              --     EDW_PREPROD.dbo.MAP_TIME MT       
              --ON          
              --     MT.BE_ID = RDC.POSTING_DAY__OID
              Left Outer Join 
                     EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR
              on            
                     ORGCUR.BE_ID = RDC.ORIG_ORIG_CURR_OID    
       
              --AWW Logic Tables
                     Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_EDW AP
                           ON MPD.PLCY_NBR = AP.PLCY_NBR                          
                     Left Outer Join DM_DataStandard.SunGL.BusinessTypeMap BTM
                           on BTM.EdwBusinessTypeCode = AP.US_BUSINESS_TYPE Collate Latin1_General_CI_AI
                     Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE
                           on APAE.PLCY_NBR = AP.PLCY_NBR Collate Latin1_General_CI_AI                               
/*Admin - Payee info */
              Inner join 
                           (select DISTINCT 1 as CartRow, 
                                                acct.AccountingTreatmentID, 
                                                cont.AccountCode, 
                                                cont.CreditDebit, 
                                                cont.ContraCreditDebit, 
                                                cont.Multiplier,
                                                Description,
                                                --L1 ,
                                                cust.LegalEntity, 
                                                ltrim(rtrim(upper(cust.SourceSystem))) ClaimsSource, 
                                                cust.JournalType, 
                                                cust.JournalSource, 
                                                cust.TransactionReference
                                  From 
                                         admin.AccountingTreatmentCustomizations_V6 cust                             -- This table controls any Legal Entity specfic customizations       
                                         INNER JOIN admin.AccountingTreatment_V6 acct                                                           -- Primary Table that describes an Accounting Treatment
                                                ON acct.AccountingTreatmentID = cust.AccountingTreatmentID
                                         INNER JOIN admin.AccountingTreatmentControl_v6 cont                                             -- This is the master control table for Accounting Treatments, has multiple entires for each Accounting Treatment
                                                ON acct.AccountingTreatmentID = cont.AccountingTreatmentID
                                         INNER JOIN DM_DataStandard.[SunGL].[LegalEntityBranchMap] legal  
                                         ON     cust.LegalEntity = MBU
                            where 
                                  acct.Treatment ='TPA Claim Losses'   -- This makes sure we are running the Premium Booking Accounting Treatment
                           AND 
                                  acct.SubjectArea = 'Claims'
                           and    
                                  cont.Active = 1
                           AND 
                                  legal.Active = 1     
                           AND
                              L1 not in ('DCS','DPR' ,'DCI' ,' DCT','AWL') -- Added AWL as we will Process SME (AWL) in Seperate Block
                           AND cont.AccountCode ='50101'
                           --AND cont.LegalEntity = '' -- Added so that we do not pick AWL rows f rom Control Table

                           ) AT_Admin on
                           AT_Admin.LegalEntity collate SQL_Latin1_General_CP1_CI_AS = RDC.MBU --collate SQL_Latin1_General_CP1_CI_AS  --default collation
                           and AT_Admin.ClaimsSource = 'IVOS'
/*            
              INNER JOIN  (select distinct BE_ID as Payee_ID, 'CL' + Substring(PAY.PAYEE_CD,5,8)  as PAYEE_CD from   EDW_PREPROD.dbo.ATT_PAYEE PAY ) PAY
                                  ON PAY.Payee_ID = RDC.PAYEE_OID
*/
              WHERE   INSRD_CD IN ( 'AWAU', 'AWRE', 'CIC', 'CSIC', 'DNA', 'DSI', 'GAIC', 'NUIC', 'PRIC' ,'VSIC' )
              and   Convert(VARCHAR(4),Year(RDC.accounting_period_date))  + '0' + right('0'+CONVERT(VARCHAR(4),Month(RDC.accounting_period_date)),2)   =   @Period--'01/01/2018' 
              and RDC.PAYMENTMETHOD  = 'TPA Payment'
              and RDC.CLM_IND_PD_ORIG   +  RDC.CLM_SAL_PD_ORIG + RDC.CLM_SUB_PD_ORIG <> 0
              /*
              WHERE
                           K2PERIOD_OF_TIME  <= ?
                     and 
                           K2PERIOD_OF_TIME  > ?

                     and 
                           RDC.CLM_TXN_HDR Like 'DCP%'
                     And 
                           RDC.CLM_TXN_HDR Not Like 'DCPRI%' -- Removes CLAIM CEDED PAYMENTS which are not required into Procede
                     And 
                           RDC.CLM_TXN_HDR Not Like 'DCPRR%' 
                     and 
                           isnull(RDC.CLM_ALAE_PD_USD,0) +  isnull(RDC.CLM_DEF_PD_USD,0) <> 0
                     And 
                           MCE.CLAIM_SOURCE = 'iVOS'
                     And 
                           MCE.CLM_MSTR_REF <> '-9999'
                     And 
                           MCE.CLM_SECT <> '$NOOID'
              And PM.PullToSL = 1
              and MPD.RISK_LOC_CTRY_NAME <>'CANADA' -- exclude canada data
              AND
                RDC.L01 not in ('DCS','DPR' ,'DCI' ,' DCT','ELO')
              */
--            ORDER BY MBU, CLAIM_SOURCE


UPDATE s
Set DebitCredit = case when Amount>0 then 'D' else 'C' End 
from SubLedger_V6 s
where AccountingTreatmentID = 100007
and AccountCode    in('50151','50101')
and period=@Period


UPDATE s
Set DebitCredit = case when Amount>0 then 'C' else 'D' End 
from SubLedger_V6 s
where AccountingTreatmentID = 100007
and AccountCode    not in('50151','50101')
and period=@Period


-- FIX --UAW----------------
/*
In USC we need a little more due to the intercompanies with UAW.  Please see bottom of Pivot tab in this file.  The amounts hitting 50101/50151 are perfect.  
However, in UAI, UAN, USL and USP, the offset amounts are going to 29225, which is correct.  But that is an intercompany account to UAW, so UAW needs to have the opposite in its intercompany accounts with each of those companies.  
And then further complicating this is that UAW has to net credit its TPA asset (AC 16715) similar to what happened in Canada but for all losses and lae paid.  
I’ve put what UAW should look like at the bottom with notes on how to get the amounts, and they are all formulas to the pivot above so hopefully you can follow what I did.

I don’t want to confuse you if you’re planning out how to make this happen, but we do use intercompany lookups in the CASHA AT, where we are somehow figuring out what intercompany to book based on the bank company versus transaction insurer.  
In this case the bank company is always UAW within USC only and the transaction insurer is whichever insurer is on the Paid Loss/LAE.  Canada pays their own TPA which is why theirs is working perfectly.  And I might have to add a piece for Europe.  
Waiting for Denise to get back to me on this.  It would work same as Canada.

*/


DELETE a
from subledger_v6 a
where AccountingTreatmentID =100007
and period=@Period
and AccountCode = '29225'
and L_01 = 'UAW' and LegalEntity= 'USC'

       -------------------------------------------------------------------------------------------------------
       Insert into dbo.SubLedger_V6
(AccountingTreatmentID,Period,AccountCode,TransactionDate,AMOUNT,OTHERAMOUNT,DebitCredit,CONVERSIONCODE,ConversionRate,JournalType,JournalSource,TransactionReference,Description,
LegalEntity,L_01,L_02,L_03,L_04,L_05,L_06,L_07,L_08,L_09,L_10,SubjectToPooling,SubjectToICP,SubjectToICPAssumption,DueDate,DateAdded,CATA_LOB,SourceSystem,Policy_Number,PaymentMethod,ICPPercentage,CommissionICPPercent,FETICPPercent
       ,ReportingAmount_3,ReportingAmount_4,GeneralDesc,GD8,GD9)

       select 
       AccountingTreatmentID,Period,

       CASE WHEN L_01='UAN' then '29224'
                     WHEN L_01='UAI' then '29226'
                     WHEN L_01='USL' then '29228'
                     WHEN L_01='USP' then '29229'
					 WHEN L_01='UDV' then '29234'
                                                END  AccountCode,
       TransactionDate,
        -1* Amount as Amount, -1* OtherAmount as OtherAmount,
--		DebitCredit,
       CASE WHEN DebitCredit='C' then 'D'
                     WHEN DebitCredit='D' then 'C'
       END DebitCredit,
              ConversionCode,ConversionRate,
              JournalType,JournalSource,TransactionReference,Description,LegalEntity,
       'UAW' as L_01,L_02,L_03,L_04,L_05,L_06,L_07,L_08,L_09,L_10,SubjectToPooling,
SubjectToICP,SubjectToICPAssumption,DueDate,DateAdded,CATA_LOB,SourceSystem,Policy_Number,PaymentMethod,ICPPercentage,CommissionICPPercent,FETICPPercent,-1*ReportingAmount_3,-1*ReportingAmount_4,GeneralDesc,GD9,GD8 

       from subledger_v6
       where AccountingTreatmentID =100007
       and period=@Period
       and AccountCode = '29225'
       and L_01 in ('UAI','UAN','USL','USP','UDV') and LegalEntity= 'USC'
       -------------------------------------------------------------------------------------------------------
       Insert into dbo.SubLedger_V6
(AccountingTreatmentID,Period,AccountCode,TransactionDate,AMOUNT,OTHERAMOUNT,DebitCredit,CONVERSIONCODE,ConversionRate,JournalType,JournalSource,TransactionReference,Description,
LegalEntity,L_01,L_02,L_03,L_04,L_05,L_06,L_07,L_08,L_09,L_10,SubjectToPooling,SubjectToICP,SubjectToICPAssumption,DueDate,DateAdded,CATA_LOB,SourceSystem,Policy_Number,PaymentMethod,ICPPercentage,CommissionICPPercent,FETICPPercent
       ,ReportingAmount_3,ReportingAmount_4,GeneralDesc,GD8,GD9)

       select 
       AccountingTreatmentID,Period,
       '16715' AccountCode,
       TransactionDate,
       -1*Amount,-1 *OtherAmount,
       CASE WHEN DebitCredit='C' then 'D'
                     WHEN DebitCredit='D' then 'C'
       END DebitCredit,
       ConversionCode,ConversionRate,
       JournalType,JournalSource,TransactionReference,Description,LegalEntity,
       'UAW' as L_01,L_02,L_03,L_04,L_05,L_06,L_07,L_08,L_09,L_10,SubjectToPooling,
SubjectToICP,SubjectToICPAssumption,DueDate,DateAdded,CATA_LOB,SourceSystem,Policy_Number,PaymentMethod,ICPPercentage,CommissionICPPercent,FETICPPercent,-1*ReportingAmount_3,-1*ReportingAmount_4,GeneralDesc,GD9,GD8 

       from subledger_v6
       where AccountingTreatmentID =100007
       and period=@Period
       and AccountCode in('50101','50151')
       and L_01 in ('UAI','UAN','USL','USP','UAW','UDV') and LegalEntity= 'USC'

UPDATE s
Set Description= 'Losses Paid - IVOS'
from SubLedger_V6 s
where AccountingTreatmentID = 100007
and AccountCode    not in('16715')
and period=@Period

UPDATE s
Set TransactionReference = 'Claims'
from SubLedger_V6 s
where AccountingTreatmentID = 100007
and period=@Period

END TRY

BEGIN CATCH
     EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
END CATCH




