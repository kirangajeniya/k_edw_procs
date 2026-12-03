-- Database: EDW_Staging
-- Schema: SSIS
-- Procedure: usp_STG_Lookup_Profitability


--40 minutes in dev
--33 in uat

CREATE PROCEDURE [SSIS].[usp_STG_Lookup_Profitability]
AS /*******************************************************************************************************
	**		Name:	SSIS.usp_STG_Lookup_Profitability
			12/02/2009  rmotiani
			12/28/12	rmm				proc template
			1/17/13		rmm				changed from drops to truncates
			10/12/2017  Chris O Toole	modifed to use highest limit per pol,branch,dept,lob and use
										attachments/PartOff from that limit.  Also added pol,branch,dept,lob
										to claims so the didn't cross product
			16Oct2018	Paul Cusack		Added only columns Assured NAIC & Underwriter Name as
										per EDW-2017 / EDW-2114
			2021-08-04   Brent Dej          Remove population of Property table
                        2021-08-10   Brent Dej          Fix encoding on file							
                        2021-10-08   Robert Mc Gonigle  Added more fields for AP report.
	********************************************************************************************************/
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

        DECLARE @vdt_partition_date DATETIME;
        SELECT  @vdt_partition_date = current_partition_date
        FROM    EDW_PREPROD.dbo.partition_manager
        WHERE   table_name = 'ALL';
        --SELECT @vdt_partition_date

        --ALTER INDEX NCL_LOOKUP_PROFITABILITY_assured ON edw_preprod.dbo.LOOKUP_PROFITABILITY DISABLE   
	
	
        --IF NOT EXISTS ( SELECT  1
        --                FROM    EDW_PREPROD.sys.stats
        --                WHERE   name = 'missing_stats_be_name'
        --                        AND object_id = OBJECT_ID('EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW') )
        --    CREATE STATISTICS missing_stats_be_name ON EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW(be_name)
	
	
        TRUNCATE TABLE edw_preprod.dbo.LOOKUP_PROFITABILITY;
        --SELECT * INTO sandbox.dbo.LOOKUP_PROFITABILITY_BEFORE FROM edw_preprod.dbo.LOOKUP_PROFITABILITY;
        TRUNCATE TABLE edw_preprod.dbo.LOOKUP_PROFITABILITY_PROP;

 /* Replace with new CTE code to use highest limit.*/
        WITH    L_SOURCE_CTE
                  AS ( SELECT ROW_NUMBER() OVER ( PARTITION BY pol.plcy_nbr,
                            pol.BRANCH_NAME,
                            pol.PROD_DEPT_NAME,
                            pol.PLCY_LOB_NAME ORDER BY SD.OCC_LIMIT DESC,SD.OCC_ATTACH ASC, SD.OCC_PART_OF DESC, SD.AGG_LIAB_LIMIT DESC ,SD.AGG_LIAB_ATTACH ASC , SD.AGG_LIAB_PART_OF DESC ) RowCounter ,
                            pol.ASSRD_LEGAL_NM AS Assured ,
                            pol.ASSRD_D_AND_B AS [D&B] ,
                            pol.BRKR_LEGAL_NM AS Broker ,
                            pol.BRKR_CD AS BrokerCode ,
                            pol.PLCY_NBR AS PolicyNumber ,
                            pol.INSRD_NAME AS Insurer ,
                            pol.INCEPT__1 AS Inception ,
                            pol.EXP__1 AS Expiry ,
                            pol.BRANCH_NAME AS Branch ,
                            pol.PLCY_PROD_DEPT_NAME AS Department ,
                            pol.PLCY_LOB_NAME AS LOB ,
                            SD.BE_ID ,
                            CASE WHEN ( OCC_LIMIT = 0 )
                                 THEN ( AGG_LIAB_LIMIT
                                        * sd.AGG_LIAB_EXCH_RT )
                                 ELSE ( OCC_LIMIT * sd.OCC_EXCH_RT )
                            END AS Limit ,
                            CASE WHEN ( OCC_LIMIT = 0 )
                                 THEN ( AGG_LIAB_PART_OF
                                        * sd.AGG_LIAB_EXCH_RT )
                                 ELSE ( OCC_PART_OF * sd.OCC_EXCH_RT )
                            END AS PartOf ,
                            CASE WHEN ( OCC_LIMIT = 0 )
                                 THEN ( AGG_LIAB_ATTACH
                                        * sd.AGG_LIAB_EXCH_RT )
                                 ELSE ( OCC_ATTACH * sd.OCC_EXCH_RT )
                            END AS Attachment ,
                            pol.Policy_Source AS PolicySource ,
							              pol.UW_NAME AS UnderwriterName ,
							              pol.ASSRD_NAIC AS AssuredNAIC
						FROM EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol
						LEFT JOIN EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW sd
							ON pol.PLCY_SECT_DET = sd.BE_ID
						WHERE pol.PLCY_SECT_DET = sd.BE_ID
						AND pol.PLCY_SECT_DET <> '$NOOID'
                     ),
                L_CTE
                  AS ( SELECT   *
                       FROM     L_SOURCE_CTE
                       WHERE    RowCounter = 1
                     ),/* just first row when sorted on highest limit and lowest attach and highest partOf*/
                P_CTE
                  AS ( SELECT   pol.ASSRD_LEGAL_NM AS Assured ,
                                pol.ASSRD_D_AND_B AS [D&B] ,
                                pol.BRKR_LEGAL_NM AS Broker ,
                                pol.BRKR_CD AS BrokerCode ,
                                pol.PLCY_NBR AS PolicyNumber ,
                                pol.INSRD_NAME AS Insurer ,
                                pol.INCEPT__1 AS Inception ,
                                pol.EXP__1 AS Expiry ,
                                pol.BRANCH_NAME AS Branch ,
                                pol.PLCY_PROD_DEPT_NAME AS Department ,
                                pol.PLCY_LOB_NAME AS LOB ,
                                SUM(rs.PREMIUMUSD) AS Premium ,
                                pol.Policy_Source AS PolicySource ,
								                pol.UW_NAME AS UnderwriterName ,
								                pol.ASSRD_NAIC AS AssuredNAIC
						FROM EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol
						JOIN EDW_PREPROD.WHSUSR.RS_Direct_Underwriting rs
							ON pol.BE_ID = rs.DIRECT_MSTR_PLCY_OID
            WHERE rs.accounting_period_date <= @vdt_partition_date
						GROUP BY pol.PLCY_NBR, pol.BRANCH_NAME, pol.PLCY_PROD_DEPT_NAME, pol.PLCY_LOB_NAME, pol.ASSRD_LEGAL_NM
							, pol.ASSRD_D_AND_B, pol.BRKR_LEGAL_NM, pol.INCEPT__1, pol.EXP__1, pol.INSRD_NAME, pol.BRKR_CD
							, pol.Policy_Source, pol.UW_NAME, pol.ASSRD_NAIC
                     ),
                CLM_SOURCE_CTE
                  AS ( SELECT   pol.ASSRD_LEGAL_NM AS Assured ,
                                pol.ASSRD_D_AND_B AS [D&B] ,
                                pol.BRKR_LEGAL_NM AS [Broker] ,
                                pol.BRKR_CD AS BrokerCode ,
                                POL.PLCY_NBR AS PolicyNumber ,
                                pol.INSRD_NAME AS Insurer ,
                                pol.INCEPT__1 AS Inception ,
                                pol.EXP__1 AS Expiry ,
                                pol.BRANCH_NAME AS Branch ,
                                pol.PLCY_PROD_DEPT_NAME AS Department ,
                                pol.PLCY_LOB_NAME AS LOB ,
                                MAP_CLM.CLM_MSTR_REF AS ClaimNumber ,
                                COUNT(DISTINCT MAP_CLM.CLM_MSTR_REF) AS ClaimCount ,
                                CASE RIGHT(MAP_CLM.ACTN_CD, 1)
                                  WHEN 'A' THEN 1
                                  ELSE 0
                                END AS ActionA ,
                                CASE RIGHT(MAP_CLM.ACTN_CD, 1)
                                  WHEN 'C' THEN 1
                                  ELSE 0
                                END AS ActionC ,
                                CASE RIGHT(MAP_CLM.ACTN_CD, 1)
                                  WHEN 'D' THEN 1
                                  ELSE 0
                                END AS ActionD ,
                                CASE RIGHT(MAP_CLM.ACTN_CD, 1)
                                  WHEN 'P' THEN 1
                                  ELSE 0
                                END AS ActionP ,
                                CASE RIGHT(MAP_CLM.ACTN_CD, 1)
                                  WHEN 'R' THEN 1
                                  ELSE 0
                                END AS ActionR ,
                                CASE RIGHT(MAP_CLM.ACTN_CD, 1)
                                  WHEN 'B' THEN 1
                                  ELSE 0
                                END AS ActionB ,
                                CASE RIGHT(MAP_CLM.ACTN_CD, 1)
                                  WHEN 'N' THEN 1
                                  ELSE 0
                                END AS ActionN ,
                                CASE RIGHT(MAP_CLM.ACTN_CD, 1)
                                  WHEN 'X' THEN 1
                                  WHEN '9' THEN 1
                                  ELSE 0
                                END AS ActionX ,
                                CASE WHEN SUM(RS_Direct_Claims.CLM_PD_USD
                                              + RS_Direct_Claims.CLM_RES_USD) IS NULL
                                     THEN 0
                                     ELSE SUM(RS_Direct_Claims.CLM_PD_USD
                                              + RS_Direct_Claims.CLM_RES_USD)
                                END AS Incurred ,

                                --ADD OTHER RSDC COLUMNS HERE

                                SUM(RS_Direct_Claims.CLM_PD_USD) AS Gross_Loss___ALAE_Paid__USD_ ,
                                SUM(RS_Direct_Claims.CLM_RES_USD) AS Gross_Loss___ALAE_Reserve__USD_ ,
                                SUM(RS_Direct_Claims.CLM_ALAE_PD_USD) AS Gross_ALAE_Paid__USD_ ,
                                SUM(RS_Direct_Claims.CLM_ALAE_RES_USD) AS Gross_ALAE_Reserve__USD_ ,
                                (SUM(RS_Direct_Claims.CLM_ALAE_PD_USD) + SUM(RS_Direct_Claims.CLM_ALAE_RES_USD)) AS Gross_ALAE_Incurred ,
                                SUM(RS_Direct_Claims.CLM_DEF_PD_USD) AS Gross_Defense_Paid__USD_ ,
                                SUM(RS_Direct_Claims.CLM_DEF_RES_USD) AS Gross_Defense_Reserve__USD_ ,
                                (SUM(RS_Direct_Claims.CLM_DEF_PD_USD) + SUM(RS_Direct_Claims.CLM_DEF_RES_USD)) AS Gross_Defense_Incurred ,
                                SUM(RS_Direct_Claims.CLM_EXP_PD_USD) AS Gross_Expense_Paid__USD_ ,
                                SUM(RS_Direct_Claims.CLM_EXP_RES_USD) AS Gross_Expense_Reserve__USD_ ,
                                (SUM(RS_Direct_Claims.CLM_EXP_PD_USD) + SUM(RS_Direct_Claims.CLM_EXP_PD_USD)) AS Gross_Expense_Incurred ,
                                SUM(RS_Direct_Claims.CLM_IND_PD_USD) AS Gross_Indemnity_Paid__USD_ ,
                                SUM(RS_Direct_Claims.CLM_IND_RES_USD) AS Gross_Indemnity_Reserve__USD_ ,
                                (SUM(RS_Direct_Claims.CLM_IND_PD_USD) + SUM(RS_Direct_Claims.CLM_IND_RES_USD)) AS Gross_Indemnity_Incurred ,
                                SUM(RS_Direct_Claims.CLM_LEG_PD_USD) AS Gross_Legal_Paid__USD_ ,
                                SUM(RS_Direct_Claims.CLM_LEG_RES_USD) AS Gross_Legal_Reserve__USD_ ,
                                (SUM(RS_Direct_Claims.CLM_LEG_PD_USD) + SUM(RS_Direct_Claims.CLM_LEG_RES_USD)) AS Gross_Legal_Incurred ,
                                SUM(RS_Direct_Claims.CLM_LIT_PD_USD) AS Gross_Litigation_Paid__USD_ ,
                                SUM(RS_Direct_Claims.CLM_LIT_RES_USD) AS Gross_Litigation_Reserve__USD_ ,
                                (SUM(RS_Direct_Claims.CLM_LIT_PD_USD) + SUM(RS_Direct_Claims.CLM_LIT_RES_USD)) AS Gross_Litigation_Incurred ,
                                SUM(RS_Direct_Claims.CLM_SAL_PD_USD) AS Gross_Salvage_Paid__USD_ ,
                                SUM(RS_Direct_Claims.CLM_SAL_RES_USD) AS Gross_Salvage_Reserve__USD_ ,
                                (SUM(RS_Direct_Claims.CLM_SAL_PD_USD) + SUM(RS_Direct_Claims.CLM_SAL_RES_USD)) AS Gross_Salvage_Incurred ,
                                SUM(RS_Direct_Claims.CLM_SUB_PD_USD) AS Gross_Subrogation_Paid__USD_ ,
                                SUM(RS_Direct_Claims.CLM_SUB_RES_USD) AS Gross_Subrogation_Reserve__USD_ ,
                                (SUM(RS_Direct_Claims.CLM_SUB_PD_USD) + SUM(RS_Direct_Claims.CLM_SUB_RES_USD)) AS Gross_Subrogation_Incurred ,
                                pol.Policy_Source AS PolicySource ,
								                pol.UW_NAME AS UnderwriterName ,
								                pol.ASSRD_NAIC AS AssuredNAIC
                       FROM     ( ( SELECT  BE_ID ,
                                            CLM_MSTR_REF ,
                                            ACTN_CD ,
                                            MSTR_PLCY_PARENT
                                    FROM    EDW_PREPROD.dbo.MAP_CLM_EDW MAP_CLM
                                    WHERE   MAP_CLM.clm_mstr_ref <> '-9999'
                                            AND MAP_CLM.CLM_SECT <> '$NOOID'
                                  ) MAP_CLM
                                  INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL
									ON MAP_CLM.MSTR_PLCY_PARENT = POL.BE_ID
                                )
                                LEFT OUTER JOIN EDW_PREPROD.WHSUSR.RS_Direct_Claim RS_Direct_Claims
									ON MAP_CLM.BE_ID = RS_Direct_Claims.CLM_SECT_OID
                  WHERE RS_Direct_Claims.accounting_period_date <= @vdt_partition_date
                       GROUP BY POL.PLCY_NBR, pol.BRANCH_NAME, pol.PLCY_PROD_DEPT_NAME, pol.PLCY_LOB_NAME, pol.ASSRD_LEGAL_NM, 
							pol.ASSRD_D_AND_B, pol.BRKR_LEGAL_NM, pol.INCEPT__1, pol.EXP__1, pol.INSRD_NAME, pol.BRKR_CD
							, RIGHT(MAP_CLM.ACTN_CD, 1), MAP_CLM.CLM_MSTR_REF, pol.Policy_Source, pol.UW_NAME, pol.ASSRD_NAIC
                     ),
                CLM_CTE
                  AS ( SELECT   Assured ,
                                [D&B] ,
                                [Broker] ,
                                BrokerCode ,
                                PolicyNumber ,
                                Insurer ,
                                Inception ,
                                Expiry ,
                                Branch ,
                                Department ,
                                LOB ,
                                ISNULL(SUM(ClaimCount), 0) AS ClaimCount ,
                                ISNULL(SUM(ActionA), 0) AS ActionA ,
                                ISNULL(SUM(ActionC), 0) AS ActionC ,
                                ISNULL(SUM(ActionD), 0) AS ActionD ,
                                ISNULL(SUM(ActionP), 0) AS ActionP ,
                                ISNULL(SUM(ActionR), 0) AS ActionR ,
                                ISNULL(SUM(ActionB), 0) AS ActionB ,
                                ISNULL(SUM(ActionN), 0) AS ActionN ,
                                ISNULL(SUM(ActionX), 0) AS ActionX ,
                                ISNULL(SUM(Incurred), 0) AS Incurred ,

                                ISNULL(SUM(Gross_Loss___ALAE_Paid__USD_), 0) AS Gross_Loss___ALAE_Paid__USD_ ,
                                ISNULL(SUM(Gross_Loss___ALAE_Reserve__USD_), 0) AS Gross_Loss___ALAE_Reserve__USD_ ,
                                ISNULL(SUM(Gross_ALAE_Paid__USD_), 0) AS Gross_ALAE_Paid__USD_ ,
                                ISNULL(SUM(Gross_ALAE_Reserve__USD_), 0) AS Gross_ALAE_Reserve__USD_ ,
                                ISNULL(SUM(Gross_ALAE_Incurred), 0) AS Gross_ALAE_Incurred ,
                                ISNULL(SUM(Gross_Defense_Paid__USD_), 0) AS Gross_Defense_Paid__USD_ ,
                                ISNULL(SUM(Gross_Defense_Reserve__USD_), 0) AS Gross_Defense_Reserve__USD_ ,
                                ISNULL(SUM(Gross_Defense_Incurred), 0) AS Gross_Defense_Incurred ,
                                ISNULL(SUM(Gross_Expense_Paid__USD_), 0) AS Gross_Expense_Paid__USD_ ,
                                ISNULL(SUM(Gross_Expense_Reserve__USD_), 0) AS Gross_Expense_Reserve__USD_ ,
                                ISNULL(SUM(Gross_Expense_Incurred), 0) AS Gross_Expense_Incurred ,
                                ISNULL(SUM(Gross_Indemnity_Paid__USD_), 0) AS Gross_Indemnity_Paid__USD_ ,
                                ISNULL(SUM(Gross_Indemnity_Reserve__USD_), 0) AS Gross_Indemnity_Reserve__USD_ ,
                                ISNULL(SUM(Gross_Indemnity_Incurred), 0) AS Gross_Indemnity_Incurred ,
                                ISNULL(SUM(Gross_Legal_Paid__USD_), 0) AS Gross_Legal_Paid__USD_ ,
                                ISNULL(SUM(Gross_Legal_Reserve__USD_), 0) AS Gross_Legal_Reserve__USD_ ,
                                ISNULL(SUM(Gross_Legal_Incurred), 0) AS Gross_Legal_Incurred ,
                                ISNULL(SUM(Gross_Litigation_Paid__USD_), 0) AS Gross_Litigation_Paid__USD_ ,
                                ISNULL(SUM(Gross_Litigation_Reserve__USD_), 0) AS Gross_Litigation_Reserve__USD_ ,
                                ISNULL(SUM(Gross_Litigation_Incurred), 0) AS Gross_Litigation_Incurred ,
                                ISNULL(SUM(Gross_Salvage_Paid__USD_), 0) AS Gross_Salvage_Paid__USD_ ,
                                ISNULL(SUM(Gross_Salvage_Reserve__USD_), 0) AS Gross_Salvage_Reserve__USD_ ,
                                ISNULL(SUM(Gross_Salvage_Incurred), 0) AS Gross_Salvage_Incurred ,
                                ISNULL(SUM(Gross_Subrogation_Paid__USD_), 0) AS Gross_Subrogation_Paid__USD_ ,
                                ISNULL(SUM(Gross_Subrogation_Reserve__USD_), 0) AS Gross_Subrogation_Reserve__USD_ ,
                                ISNULL(SUM(Gross_Subrogation_Incurred), 0) AS Gross_Subrogation_Incurred ,
                                PolicySource ,
								                UnderwriterName ,
								                AssuredNAIC
                       FROM     CLM_SOURCE_CTE
                       GROUP BY PolicyNumber, Branch, Department, LOB, Assured, [D&B], [Broker], BrokerCode 
							, Insurer, Inception, Expiry, PolicySource, UnderwriterName, AssuredNAIC
                     )
            INSERT  EDW_PREPROD.dbo.LOOKUP_PROFITABILITY
                    ( Assured ,
                      [D&B] ,
                      [Broker] ,
                      BrokerCode ,
                      PolicyNumber ,
                      Insurer ,
                      Inception ,
                      Expiry ,
                      Branch ,
                      Department ,
                      LOB ,
                      Limit ,
                      PartOf ,
                      Attachment ,
                      Premium ,
                      ClaimCount ,
                      ActionA ,
                      ActionC ,
                      ActionD ,
                      ActionP ,
                      ActionR ,
                      ActionB ,
                      ActionN ,
                      ActionX ,
                      Incurred ,

                      Gross_Loss___ALAE_Paid__USD_ ,
                      Gross_Loss___ALAE_Reserve__USD_ ,
                      Gross_ALAE_Paid__USD_ ,
                      Gross_ALAE_Reserve__USD_ ,
                      Gross_ALAE_Incurred ,
                      Gross_Defense_Paid__USD_ ,
                      Gross_Defense_Reserve__USD_ ,
                      Gross_Defense_Incurred ,
                      Gross_Expense_Paid__USD_ ,
                      Gross_Expense_Reserve__USD_ ,
                      Gross_Expense_Incurred ,
                      Gross_Indemnity_Paid__USD_ ,
                      Gross_Indemnity_Reserve__USD_ ,
                      Gross_Indemnity_Incurred ,
                      Gross_Legal_Paid__USD_ ,
                      Gross_Legal_Reserve__USD_ ,
                      Gross_Legal_Incurred ,
                      Gross_Litigation_Paid__USD_ ,
                      Gross_Litigation_Reserve__USD_ ,
                      Gross_Litigation_Incurred ,
                      Gross_Salvage_Paid__USD_ ,
                      Gross_Salvage_Reserve__USD_ ,
                      Gross_Salvage_Incurred ,
                      Gross_Subrogation_Paid__USD_ ,
                      Gross_Subrogation_Reserve__USD_ ,
                      Gross_Subrogation_Incurred ,
                      LR ,
                      --[Department_Premium] ,
                      --[Report_Premium] ,
                      --Department_loss ,
                      --Report_loss ,
                      --[Department_LR] ,
                      --[Report_LR] ,
                      PolicySource ,
                      UnderwriterName ,
                      AssuredNAIC
                    )
                    SELECT  COALESCE(P_CTE.Assured, P_CTE.Assured) Assured ,
                            COALESCE(P_CTE.[D&B], CLM_CTE.[D&B]) AS [D&B] ,
                            COALESCE(P_CTE.[Broker], CLM_CTE.[Broker]) AS [Broker] ,
                            COALESCE(P_CTE.BrokerCode, CLM_CTE.BrokerCode) BrokerCode ,
                            COALESCE(P_CTE.PolicyNumber, CLM_CTE.PolicyNumber) PolicyNumber ,
                            COALESCE(P_CTE.Insurer, CLM_CTE.Insurer) Insurer ,
                            COALESCE(P_CTE.Inception, CLM_CTE.Inception) Inception ,
                            COALESCE(P_CTE.Expiry, CLM_CTE.Expiry) Expiry ,
                            COALESCE(P_CTE.Branch, CLM_CTE.Branch) Branch ,
                            COALESCE(P_CTE.Department, CLM_CTE.Department) Department ,
                            COALESCE(P_CTE.LOB, CLM_CTE.LOB) LOB ,
                            COALESCE(( Limit ), 0) Limit ,
                            COALESCE(( PartOf ), 0) PartOf ,
                            COALESCE(( Attachment ), 0) Attachment ,
                            COALESCE(( P_CTE.Premium ), 0) AS Premium ,
                            ISNULL(CLM_CTE.ClaimCount, 0) AS ClaimCount ,
                            ISNULL(CLM_CTE.ActionA, 0) AS ActionA ,
                            ISNULL(CLM_CTE.ActionC, 0) AS ActionC ,
                            ISNULL(CLM_CTE.ActionD, 0) AS ActionD ,
                            ISNULL(CLM_CTE.ActionP, 0) AS ActionP ,
                            ISNULL(CLM_CTE.ActionR, 0) AS ActionR ,
                            ISNULL(CLM_CTE.ActionB, 0) AS ActionB ,
                            ISNULL(CLM_CTE.ActionN, 0) AS ActionN ,
                            ISNULL(CLM_CTE.ActionX, 0) AS ActionX ,
                            ISNULL(CLM_CTE.Incurred, 0) AS Incurred ,

                            ISNULL(CLM_CTE.Gross_Loss___ALAE_Paid__USD_, 0) AS Gross_Loss___ALAE_Paid__USD_ ,
                            ISNULL(CLM_CTE.Gross_Loss___ALAE_Reserve__USD_, 0) AS Gross_Loss___ALAE_Reserve__USD_ ,
                            ISNULL(CLM_CTE.Gross_ALAE_Paid__USD_, 0) AS Gross_ALAE_Paid__USD_ ,
                            ISNULL(CLM_CTE.Gross_ALAE_Reserve__USD_, 0) AS Gross_ALAE_Reserve__USD_ ,
                            ISNULL(CLM_CTE.Gross_ALAE_Incurred, 0) AS Gross_ALAE_Incurred ,
                            ISNULL(CLM_CTE.Gross_Defense_Paid__USD_, 0) AS Gross_Defense_Paid__USD_ ,
                            ISNULL(CLM_CTE.Gross_Defense_Reserve__USD_, 0) AS Gross_Defense_Reserve__USD_ ,
                            ISNULL(CLM_CTE.Gross_Defense_Incurred, 0) AS Gross_Defense_Incurred ,
                            ISNULL(CLM_CTE.Gross_Expense_Paid__USD_, 0) AS Gross_Expense_Paid__USD_ ,
                            ISNULL(CLM_CTE.Gross_Expense_Reserve__USD_, 0) AS Gross_Expense_Reserve__USD_ ,
                            ISNULL(CLM_CTE.Gross_Expense_Incurred, 0) AS Gross_Expense_Incurred ,
                            ISNULL(CLM_CTE.Gross_Indemnity_Paid__USD_, 0) AS Gross_Indemnity_Paid__USD_ ,
                            ISNULL(CLM_CTE.Gross_Indemnity_Reserve__USD_, 0) AS Gross_Indemnity_Reserve__USD_ ,
                            ISNULL(CLM_CTE.Gross_Indemnity_Incurred, 0) AS Gross_Indemnity_Incurred ,
                            ISNULL(CLM_CTE.Gross_Legal_Paid__USD_, 0) AS Gross_Legal_Paid__USD_ ,
                            ISNULL(CLM_CTE.Gross_Legal_Reserve__USD_, 0) AS Gross_Legal_Reserve__USD_ ,
                            ISNULL(CLM_CTE.Gross_Legal_Incurred, 0) AS Gross_Legal_Incurred ,
                            ISNULL(CLM_CTE.Gross_Litigation_Paid__USD_, 0) AS Gross_Litigation_Paid__USD_ ,
                            ISNULL(CLM_CTE.Gross_Litigation_Reserve__USD_, 0) AS Gross_Litigation_Reserve__USD_ ,
                            ISNULL(CLM_CTE.Gross_Litigation_Incurred, 0) AS Gross_Litigation_Incurred ,
                            ISNULL(CLM_CTE.Gross_Salvage_Paid__USD_, 0) AS Gross_Salvage_Paid__USD_ ,
                            ISNULL(CLM_CTE.Gross_Salvage_Reserve__USD_, 0) AS Gross_Salvage_Reserve__USD_ ,
                            ISNULL(CLM_CTE.Gross_Salvage_Incurred, 0) AS Gross_Salvage_Incurred ,
                            ISNULL(CLM_CTE.Gross_Subrogation_Paid__USD_, 0) AS Gross_Subrogation_Paid__USD_ ,
                            ISNULL(CLM_CTE.Gross_Subrogation_Reserve__USD_, 0) AS Gross_Subrogation_Reserve__USD_ ,
                            ISNULL(CLM_CTE.Gross_Subrogation_Incurred, 0) AS Gross_Subrogation_Incurred ,
                            CASE WHEN COALESCE(( P_CTE.Premium ), 0) = 0
                                 THEN 0
                                 WHEN ISNULL(CLM_CTE.Incurred, 0) = 0 THEN 0
                                 ELSE CLM_CTE.Incurred / P_CTE.premium
                            END AS LR ,

                            --0.0 AS [Department_Premium] ,
                            --0.0 AS [Report_Premium] ,
                            --0.0 AS Department_loss ,
                            --0.0 AS Report_loss ,
                            --0.0 AS [Department_LR] ,
                            --0.0 AS [Report_LR] ,

                            P_CTE.PolicySource ,
                            P_CTE.UnderwriterName ,
							              P_CTE.AssuredNAIC
                    FROM    P_CTE
                            LEFT OUTER JOIN L_CTE L_CTE ON P_CTE.PolicyNumber = L_CTE.PolicyNumber
                                                           AND P_CTE.Branch = L_CTE.Branch
                                                           AND P_CTE.Department = L_CTE.Department
                                                           AND P_CTE.LOB = L_CTE.LOB
                            FULL OUTER JOIN CLM_CTE ON P_CTE.PolicyNumber = CLM_CTE.PolicyNumber
                                                       AND P_CTE.Branch = CLM_CTE.Branch
                                                       AND P_CTE.Department = CLM_CTE.Department
                                                       AND P_CTE.LOB = CLM_CTE.LOB


-------------------------------------------------------------------------------------------------
--- Claim counts                                                                              ---
--- We want to count the claims associated with each policy, even if there is no RSDC record  ---
-------------------------------------------------------------------------------------------------

IF EXISTS ( SELECT  *
            FROM    tempdb.dbo.sysobjects
            WHERE   id = OBJECT_ID('tempdb.dbo.##DistinctClaimsByLOB') )
    DROP TABLE ##DistinctClaimsByLOB;

SELECT DISTINCT MAP_CLM.CLM_MSTR_REF, MAP_CLM.ACTN_CD, POL.PLCY_NBR, POL.PLCY_LOB_NAME
--DROP TABLE ##DistinctClaimsByLOB
INTO ##DistinctClaimsByLOB
FROM EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL
JOIN EDW_PREPROD.dbo.MAP_CLM_EDW MAP_CLM
ON MAP_CLM.MSTR_PLCY_PARENT = POL.BE_ID
JOIN EDW_PreProd.dbo.LOOKUP_PROFITABILITY lkp
ON POL.PLCY_NBR = lkp.PolicyNumber
AND POL.PLCY_LOB_NAME = lkp.LOB
WHERE MAP_CLM.clm_mstr_ref <> '-9999'
AND MAP_CLM.CLM_SECT <> '$NOOID'

IF EXISTS ( SELECT  *
            FROM    tempdb.dbo.sysobjects
            WHERE   id = OBJECT_ID('tempdb.dbo.##PolicyClaimCount') )
    DROP TABLE ##PolicyClaimCount;

SELECT PLCY_NBR, PLCY_LOB_NAME,
                                COUNT(DISTINCT CLM_MSTR_REF) AS ClaimCount ,
                                SUM(CASE RIGHT(ACTN_CD, 1)
                                  WHEN 'A' THEN 1
                                  ELSE 0
                                END) AS ActionA ,
                                SUM(CASE RIGHT(ACTN_CD, 1)
                                  WHEN 'C' THEN 1
                                  ELSE 0
                                END) AS ActionC ,
                                SUM(CASE RIGHT(ACTN_CD, 1)
                                  WHEN 'D' THEN 1
                                  ELSE 0
                                END) AS ActionD ,
                                SUM(CASE RIGHT(ACTN_CD, 1)
                                  WHEN 'P' THEN 1
                                  ELSE 0
                                END) AS ActionP ,
                                SUM(CASE RIGHT(ACTN_CD, 1)
                                  WHEN 'R' THEN 1
                                  ELSE 0
                                END) AS ActionR ,
                                SUM(CASE RIGHT(ACTN_CD, 1)
                                  WHEN 'B' THEN 1
                                  ELSE 0
                                END) AS ActionB ,
                                SUM(CASE RIGHT(ACTN_CD, 1)
                                  WHEN 'N' THEN 1
                                  ELSE 0
                                END) AS ActionN ,
                                SUM(CASE RIGHT(ACTN_CD, 1)
                                  WHEN 'X' THEN 1
                                  WHEN '9' THEN 1
                                  ELSE 0
                                END) AS ActionX
--DROP TABLE ##PolicyClaimCount
INTO ##PolicyClaimCount
FROM ##DistinctClaimsByLOB
GROUP BY PLCY_NBR, PLCY_LOB_NAME

UPDATE lkp
SET ClaimCount = tmp.ClaimCount
, ActionA = tmp.ActionA
, ActionC = tmp.ActionC
, ActionD = tmp.ActionD
, ActionP = tmp.ActionP
, ActionR = tmp.ActionR
, ActionB = tmp.ActionB
, ActionN = tmp.ActionN
, ActionX = tmp.ActionX
FROM
edw_preprod.dbo.LOOKUP_PROFITABILITY lkp
JOIN ##PolicyClaimCount tmp
ON lkp.PolicyNumber = tmp.PLCY_NBR
AND tmp.PLCY_LOB_NAME = lkp.LOB
WHERE lkp.ClaimCount = 0


---------------------------------------------------------------
--- Update Totals                                           ---
--- Not needed - these need to be calculated in the report  ---
---------------------------------------------------------------
/*
IF EXISTS ( SELECT  *
              FROM    tempdb.dbo.sysobjects
              WHERE   id = OBJECT_ID('tempdb.dbo.##Department_Totals') )
  DROP TABLE ##Department_Totals;

--now with each rsdu record having a premium value, we can calculate the department and report totals and update those fields accordingly
SELECT Department, SUM(Premium) AS Department_Premium, SUM(Incurred) AS Department_loss
INTO ##Department_Totals
FROM EDW_PREPROD.dbo.LOOKUP_PROFITABILITY
GROUP BY Department

UPDATE lkp
SET Department_Premium = tmp.Department_Premium, Department_loss = tmp.Department_loss
FROM EDW_PREPROD.dbo.LOOKUP_PROFITABILITY lkp
JOIN ##Department_Totals tmp
ON lkp.Department = tmp.Department

DECLARE @Report_Premium [decimal](38, 21)
DECLARE @Report_loss [decimal](38, 21)

SELECT @Report_Premium = SUM(Premium) FROM EDW_PREPROD.dbo.LOOKUP_PROFITABILITY 
SELECT @Report_loss = SUM(Incurred) FROM EDW_PREPROD.dbo.LOOKUP_PROFITABILITY 

UPDATE lkp
SET Report_Premium = @Report_Premium, Report_loss = @Report_loss
FROM EDW_PREPROD.dbo.LOOKUP_PROFITABILITY lkp

UPDATE lkp
SET Department_LR = CASE WHEN COALESCE(( Department_Premium ), 0) = 0
                         THEN 0
                         WHEN ISNULL(Department_loss, 0) = 0 THEN 0
                         ELSE Department_loss / Department_Premium
                    END
FROM EDW_PREPROD.dbo.LOOKUP_PROFITABILITY lkp


UPDATE lkp
SET Report_LR = CASE WHEN COALESCE(( Report_Premium ), 0) = 0
                         THEN 0
                         WHEN ISNULL(Report_loss, 0) = 0 THEN 0
                         ELSE Report_loss / Report_Premium
                    END
FROM EDW_PREPROD.dbo.LOOKUP_PROFITABILITY lkp
*/

--ALTER INDEX NCL_LOOKUP_PROFITABILITY_assured ON edw_preprod.dbo.LOOKUP_PROFITABILITY REBUILD WITH(MAXDOP=8, SORT_IN_TEMPDB = ON, FILLFACTOR = 99)   

						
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


