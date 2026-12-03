-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_AccountTDS_load_CDC


CREATE  PROCEDURE [dbo].[usp_AccountTDS_load_CDC]
AS /*****************************************************************************
            **   Name:  [dbo].[usp_AccountTDS_load_CDC]
            **   Desc:     updates table
            **   Tables:   [EDW_STAGING].[dbo].[STG_TDS_Account]*
            **               
            **
            **    Date:			Author:             Description:
            **    ----------    ------------        ---------------------------------------
            **    9Jan2012    Suzanne Hirbour       Conversion from legacy .sql file
            **	  6Sep2013	  Tom Quinn             Fix for missing branches when no section
			**	  7Oct2014	  Tom Quinn             Temp fix for entry user code for allocations table
            **	  16Jan2015	  Tom Quinn				Allocation Time Fix BUETIM length	
			**	  19May2016	  Tom Quinn				Add case statements for e5manu and e5mase using E5TAQR
			**	  13Jun2018   Gray Eastaugh			Update to remove zwe9 due te reliability issues.  Use Zse5 date logic instead to determine which rows are 'new'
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
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    IF NOT EXISTS ( SELECT  etl_controller_key
                    FROM    ETL.dbo.etl_controller
                    WHERE   process_name = @vs_process_name )
        BEGIN
              
            SET @vs_user_message = 'Error: Initial logging failed '
                + @vs_process_name + '.  Process was halted.'
                            
            /*Log error in error_log table */

            EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
                @object_name = @vs_object_name,
                @user_message = @vs_user_message, @status = 0,
                @remedy = 'Contact EDW team'

            /*Raise error to SQL Agent*/
        
            
            SET @vn_error_severity = 1;
            SET @vn_error_state = 10;
            RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )
        END

    ELSE
        BEGIN


            BEGIN TRY 

                BEGIN TRANSACTION 
                                

                TRUNCATE TABLE EDW_STAGING.dbo.STG_TDS_interAccountBase
                TRUNCATE TABLE EDW_STAGING.dbo.STG_TDS_Account_Allocation
                TRUNCATE TABLE [EDW_STAGING].[dbo].[STG_TDS_Account]
				 
                INSERT  INTO [EDW_Staging].[dbo].[STG_TDS_interAccountBase]
                        ( [StatsLedgerSeq] ,
                          [StatsPostingSeq] ,
                          [StatsHeaderSeq] ,
                          [StatsSectionSeq] ,
                          [AcctMasterSeq] ,
                          [JournalTypeCode] ,
                          [TransactionTypeCode] ,
                          [MasterNum] ,
                          [MasterSeq] ,
                          [MasterEndNum] ,
                          [SectionSeq] ,
                          [Layer_CD] ,
                          [SectionDetailSeq] ,
                          [SectionDetailEndNum] ,
                          [CovSeq] ,
                          [CovEndNum] ,
                          [GrossRI] ,
                          [SettlementDueDate] ,
                          [EntryDate] ,
                          [Genius_TransactionDate] ,
                          [TransactionDate] ,
                          [AuditNumber] ,
                          [ClosedAmtOrig] ,
                          [ClosedAmtAcct] ,
                          [TotAllocAmtOrig] ,
                          [TotAllocAmtUSD] ,
                          [SettXDiffUSD] ,
                          [WriteOffOrig] ,
                          [WriteOffUSD] ,
                          [WriteOffSett] ,
                          [WriteOffSettCurr] ,
                          [AccountingDate] ,
                          [AccountingPeriod] ,
                          [OrigCurrency] ,
                          [Trans_Origin] ,
                          [PayeeCode] ,
                          [TransDesc] ,
                          [AllocationStatus] ,
                          [TransactionBranchCode] ,
                          [TransactionBrokerCode] ,
                          [TransactionInsurerCode] ,
                          [TransactionAssuredCode] ,
                          [NarrativeGroupCode] ,
                          [TransactionRef1] ,
                          [TransactionRef2] ,
                          [PreAllocationGroup] ,
                          [TransactionLineOfBusinessCode] ,
                          [TransactionASLOB]
						  /*, [Created_AllocNumber] */
                        )
                        SELECT 
								E5MINB --AS StatsLedgerSeq
                                ,
                                E5E6CD --AS StatsPostingSeq
                                ,
                                E5E0CD --AS StatsHeaderSeq 
                                ,
                                ZSE2.E2E2CD --as StatsSectionSeq
                                ,
                                E5MPNB --AS AcctMasterSeq 
                                ,
                                E5RXST --AS JournalTypeCode 
                                ,
                                E5TRRF --AS TransactionTypeCode
                                --,
                                --E5MANU --AS MasterNum 
                                ,
								CASE 
								WHEN e5manu = '' AND zumaLink.mamanu IS NOT NULL 
								THEN zumaLink.mamanu ELSE
								 e5manu END E5MANU
								 ,
                                --E5MASE --AS MasterSeq
                                --,
								CASE 
								WHEN e5mase = '' AND zumaLink.mamase IS NOT NULL 
								THEN zumaLink.mamase ELSE
								 e5mase END E5MASE
                                 ,
                                E5EDNO --AS MasterEndNum 
                                ,
                                E5RKRS --AS SectionSeq 
			--	, Layer_CD
                                ,
                                CASE WHEN ( ZSE2.E2SXCD IS NULL )
                                          AND ( E5RKRS IS NOT NULL )
                                          AND ( E5PRCO LIKE 'PROPU%' )
                                          AND ( SFSFIT LIKE 'L%' ) THEN SFSFIT
                                     ELSE ISNULL(ZSE2.E2SXCD, '*BK')
                                END --as Layer_CD
						--isnull(ZSE2.E2SXCD,'*BK') as Layer_CD
                                ,
                                E5SDSQ --AS SectionDetailSeq
                                ,
                                E5SFEN --AS SectionDetailEndNum
                                ,
                                E5CVSQ --AS CovSeq
                                ,
                                E5CVEN --AS CovEndNum
                                ,
                                E5GRII --AS GrossRI
                                ,
                                CASE WHEN LEN(E5SIDT) <> 7 THEN '01/01/1900'
                                     ELSE LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), E5SIDT),
                                                              2, 6))), 4), 2)
                                          + '/'
                                          + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), E5SIDT),
                                                              2, 6))), 2)
                                          + '/20'
                                          + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), E5SIDT),
                                                              2, 6))), 2)
                                END --As SettlementDueDate 
                                ,
                                '20' + SUBSTRING(CONVERT(VARCHAR(9), E5DJD1),
                                                 2, 2) + 'M'
                                + SUBSTRING(CONVERT(VARCHAR(9), E5DJD1), 4, 2)
                                + 'D' + RIGHT(CONVERT(VARCHAR(9), E5DJD1), 2) -- AS EntryDate
                                ,
                                '20' + SUBSTRING(CONVERT(VARCHAR(9), E5FGTD),
                                                 2, 2) + 'M'
                                + SUBSTRING(CONVERT(VARCHAR(9), E5FGTD), 4, 2)
                                + 'D' + RIGHT(CONVERT(VARCHAR(9), E5FGTD), 2)  --AS Genius_TransactionDate
                                ,
                                LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), E5DJD1),
                                                              2, 6))), 4), 2)
                                + '/'
                                + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), E5DJD1),
                                                              2, 6))), 2)
                                + '/20'
                                + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), E5DJD1),
                                                             2, 6))), 2)
                                + ' 00:00:00'--AS TransactionDate   
                                ,
                                E5TAQV --AS AuditNumber 
                                ,
                                E5TARC --AS ClosedAmtOrig
                                ,
                                E5TARA --AS ClosedAmtAcct
                                ,
                                E5TARH --AS TotAllocAmtOrig 
                                ,
                                E5TARE --AS TotAllocAmtUSD 
                                ,
                                E5E5AA --AS SettXDiffUSD
                                ,
                                E5E5A7 --AS WriteOffOrig 
                                ,
                                E5E5A8 --AS WriteOffUSD 
                                ,
                                E5B347 --AS WriteOffSett 
                                ,
                                E5N2CD --AS WriteOffSettCurr
                                ,
                                '20' + SUBSTRING(CONVERT(VARCHAR(9), E5SQTX),
                                                 2, 2) + 'M'
                                + SUBSTRING(CONVERT(VARCHAR(9), E5SQTX), 4, 2)
                                + 'D' + RIGHT(CONVERT(VARCHAR(9), E5SQTX), 2)  --AS AccountingDate
                                ,
                                '20' + SUBSTRING(CONVERT(VARCHAR(9), E5SQTX),
                                                 2, 2) + 'M'
                                + SUBSTRING(CONVERT(VARCHAR(9), E5SQTX), 4, 2)  -- AS AccountingPeriod   
                                ,
                                E5M1CD --AS OrigCurrency
                                ,
                                E5E0F8 --AS Trans_Origin
                                ,
                                RTRIM(E5G0PY) A--S PayeeCode
                                ,
                                E5PGTX --AS TransDesc
                                ,
                                RTRIM(E5TARI) --AS AllocationStatus
				/*, CASE WHEN E0CNCD in ('NUIC','AWAU') 
					THEN RTRIM(LEFT(E0MABN,LEN(E0MABN)-1)) 
					ELSE RTRIM(E0MABN) 
					END --AS TransactionBranchCode
				*/ ,
                                bmap.SUNBranch --AS TransactionBranchCode
			--	, RTRIM(ZSE0.E0MABN) AS TransactionBranchCode
                                ,
                                RTRIM(E5BRNC) --AS TransactionBrokerCode
                                ,
                                RTRIM(E5CNCD) --AS TransactionInsurerCode
                                ,
                                RTRIM(E5N1CD) --AS TransactionAssuredCode
                                ,
                                E5NRGU --as NarrativeGroupCode
-- transaction refs
                                ,
                                E5TAQR --AS TransactionRef1
                                ,
                                E5TAQS --AS TransactionRef2
-- Preallocation Group
                                ,
                                E5D5BX --AS PreAllocationGroup
-- Transaction LOB
                                ,
                                ZSE2.E2C2CD --as TransactionLineOfBusinessCode
-- Transaction ASLOB ADDED 04-APR-2007
                                ,
                                ZSE2.E2CVN3 --as TransactionASLOB
								/*,ZSE5.E5OANB  -- as Created by Alloc Number */

                        FROM    src_genius_db.dbo.ZSE2DF00_StatisticsSection ZSE2
                                INNER JOIN src_genius_db.dbo.ZSE0DF00_StatisticsHeader ZSE0 ON ZSE2.E2E0CD = ZSE0.E0E0CD
                                RIGHT OUTER JOIN src_genius_db.dbo.ZSE5DF00_StatisticsPosting ZSE5
                                /*INNER JOIN src_genius_db.dbo.ZWE9DF00 ZWE9 ON ZSE5.E5TAQV = ZWE9.E9EDFK*/ ON ZSE2.E2RKRS = ZSE5.E5RKRS
                                                              AND ZSE0.E0E0CD = ZSE5.E5E0CD 
                      -- tq added 21-apr-2010
                                                              AND ZSE2.E2SDSQ = ZSE5.E5SDSQ
							
						-- tq 06-Sep-2013 Fix branch issue
                                LEFT OUTER JOIN ( SELECT    e0e0cd ,
                                                            e0mabn
                                                  FROM      src_genius_db.dbo.ZSE0DF00_StatisticsHeader
                                                ) e0e0 ON e0e0.E0E0CD = E5E0CD
                                LEFT OUTER JOIN EDW_STAGING.dbo._USBranchMappings bmap -- join change here
                                ON e0e0.E0MABN = bmap.Branch
                                LEFT OUTER JOIN ( SELECT DISTINCT
                                                            sfmanu ,
                                                            sfmase ,
                                                            SFRKRS ,
                                                            sfsfit
                                                  FROM      src_genius_db.dbo.ZUSFDF00_SectionDetail
                                                ) zusf ON SFMANU = E5MANU
                                                          AND SFMASE = E5MASE
                                                          AND SFRKRS = E5RKRS
								LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master zumaLink ON zumaLink.MAPORF = E5TAQR
                        WHERE   ( ZSE5.E5RZST = '1' )
                               /* AND ( ZWE9.E9EDFN = 'ACCOUNTS' ) */
                                AND 
							( 
							/*Entry date*/		
								LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE5.E5DJD1), 2, 6))), 4), 2) + '/' + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE5.E5DJD1), 2, 6))), 2) + '/20' + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE5.E5DJD1), 2, 6))), 2)
								 >= ( SELECT CONVERT(DATETIME, etlData)  FROM  EDW_STAGING.dbo._ETLControl WHERE  etlKey = 'CDC_Date' ) 
							OR
							/* Allocated date*/	
							CASE 
								WHEN ZSE5.E5E5D2<>0  THEN LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE5.E5E5D2), 2, 6))), 4), 2) + '/' + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE5.E5E5D2), 2, 6))), 2) + '/20' + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE5.E5E5D2), 2, 6))), 2)
								ELSE '1900-01-01'
							END
								 >= ( SELECT CONVERT(DATETIME, etlData)  FROM  EDW_STAGING.dbo._ETLControl WHERE  etlKey = 'CDC_Date' ) 
							)

								

----------------------------------------------------------------------------------------------------------------------------------------------------------------




                INSERT  INTO EDW_STAGING.dbo.STG_TDS_Account
                        ( PolicySectionDetailCode ,   -- 1
                          RIPolicySectionDetailCode ,  -- 2
                          Time_TransactionDate ,   --3
                          Time_AccountingDate ,  --4
                          Time_ReportingDate ,  --5
                          Time_EntryDate ,   --6
                          Time_AccountedFromDate ,   --7
                          Time_AccountedToDate ,    --8
                          Time_AccountingPeriod ,   --9
                          Time_GeniusTransactionDate ,    --10
                          Participant_MinorParticipantCode ,  ---11
                          JournalTypeCode ,  ----12
                          TransactionTypeCode ,    --13
	---RevenueCode,  
                          OrigCurrencyCode ,   --14
                          GrossRICode ,   --15
	---PremiumFlag,  
	---AccumulationSequence,  
                          AuditNumber ,   --16
                          StatsLedgerSeq ,  --17
                          StatsHeaderSeq ,  --18
                          StatsPostingSeq ,  --19
                          StatsSectionSeq ,  --19a
                          Participant_ShareOfWhole ,  --20
                          AccountMaster , ---21
                          SettlementExchangeDifferenceUSD , --22
                          WriteOffSettlementCurrency , --23
                          WriteOffAmountSettlement , --24
                          WriteOffAmountOrig , ---25
                          WriteOffAmountUSD , ---26
                          ClosedAmountUSD , ---27
                          TotAllocAmtUSD ,  ---28
                          ClosedAmountOrig , ----29
                          TotAllocAmtOrig , --- 30
                          SettlementDueDate ,	 ---31
                          Trans_Origin ,  --32
                          PayeeCode ,    --33
                          TransDesc ,    ---34
                          AllocationStatus ,    ---35
                          TransactionBranchCode ,
                          TransactionBrokerCode ,
                          TransactionInsurerCode ,
                          TransactionAssuredCode ,
                          NarrativeGroupCode ,
	-- transaction refs
                          TransactionRef1 ,
                          TransactionRef2 ,
                          PreAllocationGroup ,
                          TransactionLineOfBusinessCode ,
                          TransactionASLOB
						  /*, [Created_AllocNumber]*/
	                    )
                        SELECT  CASE WHEN Layer_CD <> '*BK'
                                     THEN ( RTRIM(CONVERT(VARCHAR(17), EDW_Staging.dbo.ISNullOrBlank(MasterNum
                                                              + MasterSeq
                                                              + SectionSeq
                                                              + Layer_CD
                                                              + SectionDetailSeq,
                                                              '-9999'))) )
                                     ELSE ( RTRIM(CONVERT(VARCHAR(17), EDW_Staging.dbo.ISNullOrBlank(MasterNum
                                                              + MasterSeq
                                                              + SectionSeq
                                                              + SectionDetailSeq,
                                                              '-9999'))) )
                                END --AS PolicyCoverageCode  --1
                                ,
                                '-9999'  --2
                                ,
                                TransactionDate   --3
                                ,
                                EDW_Staging.dbo.ISNullOrBlank(AccountingDate,
                                                              '1900M01D01')   --4
                                ,
                                '1900M01D01'  --5
                                ,
                                EDW_Staging.dbo.ISNullOrBlank(EntryDate,
                                                              '1900M01D01')  --6
                                ,
                                '1900M01D01' --7
                                ,
                                '1900M01D01'  --8
                                ,
                                EDW_Staging.dbo.ISNullOrBlank(AccountingPeriod,
                                                              '1900M01')   --9
                                ,
                                EDW_Staging.dbo.ISNullOrBlank(Genius_TransactionDate,
                                                              '1900M01D01') --10
                                ,
                                '-9999'    --11
                                ,
                                EDW_Staging.dbo.ISNullOrBlank(JournalTypeCode,
                                                              '-9999')   --12
                                ,
                                EDW_Staging.dbo.ISNullOrBlank(TransactionTypeCode,
                                                              '-9999')   --13
			-----,'-9999'    
                                ,
                                EDW_Staging.dbo.ISNullOrBlank(OrigCurrency,
                                                              '-9999')  --14
                                ,
                                EDW_Staging.dbo.ISNullOrBlank(GrossRI, '-9999')    --15
			-----', -9999'    
			---------, '-9999'    
                                ,
                                AuditNumber    --16
                                ,
                                StatsLedgerSeq   --17
                                ,
                                StatsHeaderSeq   --18
                                ,
                                StatsPostingSeq  --19
                                ,
                                StatsSectionSeq --19a
                                ,
                                '0'   --20
                                ,
                                AcctMasterSeq    --21
                                ,
                                SettXDiffUSD  --22
                                ,
                                EDW_Staging.dbo.ISNullOrBlank(WriteOffSettCurr,
                                                              '-9999')  --23
                                ,
                                WriteOffSett   --24
                                ,
                                WriteOffOrig   --25
                                ,
                                WriteOffUSD   --26
                                ,
                                ClosedAmtAcct    --27
                                ,
                                TotAllocAmtUSD   --28
                                ,
                                ClosedAmtOrig  --29
                                ,
                                TotAllocAmtOrig  --30
                                ,
                                SettlementDueDate   --31	 
                                ,
                                EDW_Staging.dbo.ISNullOrBlank(Trans_Origin,
                                                              '-9999')    --32
                                ,
                                EDW_Staging.dbo.ISNullOrBlank(PayeeCode,
                                                              '-9999')    --33
                                ,
                                EDW_Staging.dbo.ISNullOrBlank(TransDesc,
                                                              'Uncoded')   --34
                                ,
                                EDW_Staging.dbo.ISNullOrBlank(AllocationStatus,
                                                              '-9999')   --35
                                ,
                                EDW_Staging.dbo.ISNullOrBlank(TransactionBranchCode,
                                                              '-9999') ,
                                EDW_Staging.dbo.ISNullOrBlank(TransactionBrokerCode,
                                                              '-9999') ,
                                EDW_Staging.dbo.ISNullOrBlank(TransactionInsurerCode,
                                                              '-9999') ,
                                EDW_Staging.dbo.ISNullOrBlank(TransactionAssuredCode,
                                                              '-9999') ,
                                CASE RTRIM(NarrativeGroupCode)
                                  WHEN '0' THEN '-9999'
                                  ELSE RTRIM(NarrativeGroupCode)
                                END --As NarrativeGroupCode
			
			-- transaction refs
                                ,
                                TransactionRef1 ,
                                TransactionRef2
			-- Preallocation Group
                                ,
                                EDW_Staging.dbo.ISNullOrBlank(PreAllocationGroup,
                                                              '-9999') ,
                                EDW_Staging.dbo.ISNullOrBlank(TransactionLineOfBusinessCode,
                                                              '-9999') ,
                                EDW_Staging.dbo.ISNullOrBlank(TransactionASLOB,
                                                              '-9999')
								/*,[Created_AllocNumber]*/
                        FROM    EDW_STAGING.dbo.STG_TDS_interAccountBase 
--------------------------------------------------------------------------------------------------------------------------------------------------------	
-- ** Run STG_TDS_FINANCIALS_Initial_Cleanup.sql
--UPDATE EDW_STAGING.dbo.STG_TDS_FINANCIALS 
--SET PolicySectionDetailCode = LEFT(PolicyCoverageCode, 14);

-- select * from EDW_STAGING.dbo.STG_TDS_Financials 
-- select * from EDW_STAGING.dbo.STG_TDS_Account

                UPDATE  EDW_STAGING.dbo.STG_TDS_Account
                SET     --PolicySectionDetailCode = F.PolicySectionDetailCode
                        RIPolicySectionDetailCode = F.RIPolicySectionDetailCode ,
                        Time_ReportingDate = F.Time_ReportingDate ,
                        Time_AccountedFromDate = F.Time_AccountedFromDate ,
                        Time_AccountedToDate = F.Time_AccountedToDate ,
                        Participant_MinorParticipantCode = RTRIM(F.Participant_MinorParticipantCode)
		----, RevenueCode = F.RevenueCode   --- 1 to many ZSE3
		----, PremiumFlag = F.PremiumFlag   --- 1 to many ZSE3
		----, AccumulationSequence = F.AccumulationSequence   --- 1 to many ZSE3
                        ,
                        Participant_ShareOfWhole = F.Participant_ShareOfWhole
                FROM    EDW_STAGING.dbo.STG_TDS_Account A
                        INNER JOIN EDW_STAGING.dbo.STG_TDS_Financials F ON A.AuditNumber = F.AuditNumber
                                                              AND A.StatsLedgerSeq = f.StatsLedgerSeq
                                                              AND A.StatsPostingSeq = f.StatsPostingSeq
                                                              AND a.StatsHeaderSeq = f.StatsHeaderSeq
                                                              AND a.StatsSectionSeq = f.StatsSecSeq


-------------------------------------------------------------------------------------------------------------------------------------------------------

-- fix old policy entries
                UPDATE  EDW_STAGING.dbo.STG_TDS_ACCOUNT
                SET     PolicySectionDetailCode = '00168900101001'
                WHERE   PolicySectionDetailCode = '00168900101001001';
	
                UPDATE  EDW_STAGING.dbo.STG_TDS_ACCOUNT
                SET     PolicySectionDetailCode = '50163800101001'
                WHERE   PolicySectionDetailCode = '50163800101001001';
	
                UPDATE  EDW_STAGING.dbo.STG_TDS_ACCOUNT
                SET     PolicySectionDetailCode = '50488100403999'
                WHERE   PolicySectionDetailCode = '50488100403002';
	
                UPDATE  EDW_STAGING.dbo.STG_TDS_ACCOUNT
                SET     PolicySectionDetailCode = '50844600199'
                WHERE   PolicySectionDetailCode = '50844600102001';

-- 

-- *** This query updates the Ceded RI Code to be the value of the direct policy for outwards policies with unallocated cash only
                UPDATE  EDW_STAGING.dbo.STG_TDS_Account
                SET     RIPolicySectionDetailCode = PolicySectionDetailCode
                FROM    EDW_STAGING.dbo.MAP_Policy_Kalido POL
                        INNER JOIN EDW_STAGING.dbo.STG_TDS_Account ACCT_TDS ON POL.PLCY_CD = LEFT(ACCT_TDS.PolicySectionDetailCode,
                                                              9)
                        INNER JOIN EDW_STAGING.dbo.STG_ACCT_CBE_AccountMaster ACCT_MASTER ON ACCT_TDS.AccountMaster = ACCT_MASTER.ACCT_MST_CD
                WHERE   ( POL.INWD_OTWD = 'Outwards' )
                        AND ( ACCT_TDS.AllocationStatus IN ( '1', '3' ) )
                        AND ( ACCT_TDS.TransactionTypeCode IN ( 'CSH', 'JNL' ) )
                        AND ( NOT ( ACCT_TDS.JournalTypeCode IN ( '3', '4' ) )
                            )
                        AND ( ACCT_MASTER.MNR_AC_TYPE_CD <> 'BNK' )
                        AND ( ACCT_MASTER.ACCT_CD <> 'WOFF' )
                        AND ( ACCT_MASTER.MJR_AC_TYPE_CD <> 'P&L' )





                INSERT  INTO [EDW_Staging].[dbo].[STG_TDS_Account_Allocation]
                        ( [StatsLedgerSeq] ,
                          [StatsPostingAmtSeq] ,
                          [SettComp_CD] ,
                          [AllocNumber] ,
                          [AllocDate] ,
                          [AccountingPeriod] ,
                          [EntryUser_CD] ,
                          [EntryDate] ,
                          [KalidoTransactionDate] ,
                          [EntryTime] ,
                          [AllocMethod_CD] ,
                          [AllocSessSts_CD] ,
                          [AllocReversible] ,
                          [NarrativeGrp_CD] ,
                          [AllocSource_CD] ,
                          [ReverseAllocNum] ,
                          [AllocBalLevel_CD] ,
                          [PaidAmt_CD] ,
                          [AuditNum] ,
                          [GrossRI_CD] ,
                          [OrigCurr_CD] ,
                          [SettCurr_CD] ,
                          [AcctToBaseRate] ,
                          [AcctToBaseOper] ,
                          [OrigToBaseRate] ,
                          [OrigToBaseOper] ,
                          [SettToBaseRate] ,
                          [SettToBaseOper] ,
                          [OpenAmtUSD] ,
                          [OpenAmtOrig] ,
                          [OpenAmtSett] ,
                          [AllocAmtUSD] ,
                          [AllocAmtOrig] ,
                          [AllocAmtSett] ,
                          [SettXDiffAmtUSD]
                        )
                        SELECT  A.M4MINB AS StatsLedgerSeq  --Degenerate
                                ,
                                A.M4MQNB AS StatsPostingAmtSeq  --Degenerate
                                ,
                                EDW_Staging.dbo.ISNullOrBlank(LTRIM(RTRIM(A.M4CNCD)),
                                                              '-9999') --AS SettComp_CD
                                ,
                                A.M4OOCD AS AllocNumber  --Degenerate
                                ,
                                CASE WHEN ( LEN(A.M4B320) <> 7
                                            OR A.M4B320 IS NULL
                                          ) THEN '1900M01D01'
                                     ELSE '20'
                                          + SUBSTRING(CONVERT(VARCHAR(9), A.M4B320),
                                                      2, 2) + 'M'
                                          + SUBSTRING(CONVERT(VARCHAR(9), A.M4B320),
                                                      4, 2) + 'D'
                                          + RIGHT(CONVERT(VARCHAR(9), A.M4B320),
                                                  2)
                                END --AS AllocDate
                                ,
                                CASE WHEN ( LEN(B.BUSQTX) <> 5
                                            OR B.BUSQTX IS NULL
                                          ) THEN '1900M01'
                                     ELSE '20'
                                          + SUBSTRING(CONVERT(VARCHAR(9), B.BUSQTX),
                                                      2, 2) + 'M'
                                          + SUBSTRING(CONVERT(VARCHAR(9), B.BUSQTX),
                                                      4, 2)
                                END --AS AccountingPeriod
                                ,
                                '-9999' -- AS EntryUser_CD 
				--, EDW_Staging.dbo.ISNullOrBlank(LTRIM(RTRIM(B.BUENUS)),'-9999')-- AS EntryUser_CD 
                                ,
                                CASE WHEN ( LEN(B.BUADDT) <> 7
                                            OR B.BUADDT IS NULL
                                          ) THEN '1900M01D01'
                                     ELSE '20'
                                          + SUBSTRING(CONVERT(VARCHAR(9), B.BUADDT),
                                                      2, 2) + 'M'
                                          + SUBSTRING(CONVERT(VARCHAR(9), B.BUADDT),
                                                      4, 2) + 'D'
                                          + RIGHT(CONVERT(VARCHAR(9), B.BUADDT),
                                                  2)
                                END --AS EntryDate 
                                , 
				---------------
                                CASE WHEN ( LEN(B.BUADDT) <> 7
                                            OR B.BUADDT IS NULL
                                          ) THEN '01/01/1900 00:00:00'
                                     ELSE LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), E5DJD1),
                                                              2, 6))), 4), 2)
                                          + '/'
                                          + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), E5DJD1),
                                                              2, 6))), 2)
                                          + '/20'
                                          + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), E5DJD1),
                                                              2, 6))), 2)
                                          + ' '
                                          + LEFT(CASE WHEN BUETIM IS NULL
                                                      THEN '00:00:01'
                                                      ELSE REPLICATE('0',
                                                              6 - LEN(BUETIM))
                                                           + CONVERT(VARCHAR(6), BUETIM)
                                                 END, 2) + ':'
                                          + RIGHT(LEFT(CASE WHEN BUETIM IS NULL
                                                            THEN '00:00:01'
                                                            ELSE REPLICATE('0',
                                                              6 - LEN(BUETIM))
                                                              + CONVERT(VARCHAR(6), BUETIM)
                                                       END, 4), 2) + ':'
                                          + RIGHT(CASE WHEN BUETIM IS NULL
                                                       THEN '00:00:01'
                                                       ELSE REPLICATE('0',
                                                              6 - LEN(BUETIM))
                                                            + CONVERT(VARCHAR(6), BUETIM)
                                                  END, 2)
                                END 
						------------------
                                ,
                                B.BUETIM --AS EntryTime 
                                ,
                                EDW_Staging.dbo.ISNullOrBlank(B.BUUEST,
                                                              '-9999') --AS AllocMethod_CD 
                                ,
                                EDW_Staging.dbo.ISNullOrBlank(B.BUTPST,
                                                              '-9999') --AS AllocSessSts_CD
                                ,
                                EDW_Staging.dbo.ISNullOrBlank(B.BUTQST,
                                                              '-9999') --AS AllocReversible  --Degenerate
                                ,
                                EDW_Staging.dbo.ISNullOrBlank(B.BUNRGU,
                                                              '-9999') --AS NarrativeGrp_CD  --Degenerate
                                ,
                                EDW_Staging.dbo.ISNullOrBlank(B.BUTRST,
                                                              '-9999') --AS AllocSource_CD 
                                ,
                                EDW_Staging.dbo.ISNullOrBlank(B.BURVAC,
                                                              '-9999') --AS ReverseAllocNum, --Degenerate 
                                ,
                                EDW_Staging.dbo.ISNullOrBlank(B.BUTSST,
                                                              '-9999') --AS AllocBalLevel_CD 
                                ,
                                EDW_Staging.dbo.ISNullOrBlank(A.M4SPA1,
                                                              '-9999') --AS PaidAmt_CD 
                                ,
                                C.E5TAQV AS AuditNum  --Degenerate
                                ,
                                EDW_Staging.dbo.ISNullOrBlank(C.E5GRII,
                                                              '-9999') --AS GrossRI_CD, 
                                ,
                                EDW_Staging.dbo.ISNullOrBlank(C.E5M1CD,
                                                              '-9999') --AS OrigCurr_CD, 
                                ,
                                EDW_Staging.dbo.ISNullOrBlank(A.M4OSCD,
                                                              '-9999') --AS SettCurr_CD, 
                                ,
                                A.M4E5X1 AS AcctToBaseRate  --Degenerate
                                ,
                                EDW_Staging.dbo.ISNullOrBlank(A.M4SHST,
                                                              'Uncoded') --AS AcctToBaseOper  --Degenerate
                                ,
                                A.M4E5X2 AS OrigToBaseRate--  --Degenerate
                                ,
                                EDW_Staging.dbo.ISNullOrBlank(A.M4SIST,
                                                              'Uncoded') --AS OrigToBaseOper  --Degenerate
                                ,
                                A.M4AVVA AS SettToBaseRate  --Degenerate
                                ,
                                EDW_Staging.dbo.ISNullOrBlank(A.M4SJST,
                                                              'Uncoded') --AS SettToBaseOper  --Degenerate
                                ,
                                A.M4B310 --AS OpenAmtUSD 
                                ,
                                A.M4B308 --AS OpenAmtOrig 
                                ,
                                A.M4B311 --AS OpenAmtSett 
                                ,
                                A.M4B314 --AS AllocAmtUSD 
                                ,
                                A.M4B312 --AS AllocAmtOrig 
                                ,
                                A.M4AJVA --AS AllocAmtSett 
                                ,
                                A.M4E5AB --AS SettXDiffAmtUSD
                        FROM    src_genius_db.dbo.ZSM4DF00_StatisticsPostingAmount A
                                LEFT OUTER JOIN src_genius_db.dbo.ZSE5DF00_StatisticsPosting C ON A.M4MINB = C.E5MINB
                                LEFT OUTER JOIN src_genius_db.dbo.ZSBUDF00_AllocationSession B ON A.M4OOCD = B.BUOOCD
                                --INNER JOIN src_genius_db.dbo.ZWE9DF00 ZWE9 ON C.E5TAQV = ZWE9.E9EDFK
                        WHERE   
							( 
							/*Entry date*/		
								LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), C.E5DJD1), 2, 6))), 4), 2) + '/' + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), C.E5DJD1), 2, 6))), 2) + '/20' + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), C.E5DJD1), 2, 6))), 2)
								 >= ( SELECT CONVERT(DATETIME, etlData)  FROM  EDW_STAGING.dbo._ETLControl WHERE  etlKey = 'CDC_Date' ) 
							OR
							/* Allocated date*/	
							CASE 
								WHEN C.E5E5D2<>0  THEN LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), C.E5E5D2), 2, 6))), 4), 2) + '/' + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), C.E5E5D2), 2, 6))), 2) + '/20' + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), C.E5E5D2), 2, 6))), 2)
								ELSE '1900-01-01'
							END
								 >= ( SELECT CONVERT(DATETIME, etlData)  FROM  EDW_STAGING.dbo._ETLControl WHERE  etlKey = 'CDC_Date' ) 
							)

							/*( ZWE9.E9EDFN = 'ACCOUNTS' )
                                AND ( CONVERT(DATETIME, SUBSTRING(CONVERT(VARCHAR(7), ZWE9.E9EDDT),
                                                              4, 2) + '/'
                                      + RIGHT(CONVERT(VARCHAR(7), ZWE9.E9EDDT),
                                              2) + '/20'
                                      + SUBSTRING(CONVERT(VARCHAR(7), ZWE9.E9EDDT),
                                                  2, 2)) >= ( SELECT
                                                              CONVERT(DATETIME, etlData)
                                                              FROM
                                                              EDW_STAGING.dbo._ETLControl
                                                              WHERE
                                                              etlKey = 'CDC_Date'
                                                            ) )
							*/


                                                                                                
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
                    + CAST(@vn_last_processed_event_id + 1 AS VARCHAR)
                    + ' and ' + CAST(@vn_max_event_id AS VARCHAR) + '.'

                                /*Update etl_controller:*/

                EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
                    @pn_rows_processed = @vn_rows_processed,
                    @pdt_process_start_datetime = @vdt_process_start_datetime,
                    @pdt_data_datetime = @vdt_data_datetime,
                    @pdt_process_end_datetime = @vdt_process_end_datetime,
                    @pn_error_number = @vn_error,
                    @ps_comment = @vs_user_message,
                    @pn_max_processed_event_id = @vn_max_event_id
            
                                /*Log error in error_log table */

                EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
                    @object_name = @vs_object_name,
                    @user_message = @vs_user_message, @status = 0,
                    @remedy = 'Contact EDW team'

                                /*Raise error to SQL Agent*/

                SET @vs_user_message = ERROR_MESSAGE();
                SET @vn_error_severity = ERROR_SEVERITY();
                SET @vn_error_state = ERROR_STATE();

                RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

            END CATCH     

        END




