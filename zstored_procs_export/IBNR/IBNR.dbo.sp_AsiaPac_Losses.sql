-- Database: IBNR
-- Schema: dbo
-- Procedure: sp_AsiaPac_Losses


-- sp_AsiaPac_Losses '2023/06'
CREATE PROCEDURE dbo.sp_AsiaPac_Losses
	@Period VARCHAR(7)
AS 

	/*****************************************************************************
	**		Name:	dbo.sp_AsiaPac_Losses
	**		Desc:	Builds the ITD and QTD incurred values to be used actuarial close
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		2022-06-08	Gray Eaastaugh	Initial release
	**		2023-06-20	Gray Eastaugh	Update to include eBao
	******************************************************************************/

    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
BEGIN



	IF NOT EXISTS(SELECT * FROM ibnr.admin.LastBuild WHERE AllocationSource='AsiaPac Losses')
	BEGIN
		INSERT INTO ibnr.admin.LastBuild
		(AllocationSourceID,AllocationSource,AdhocALlocationFlag,LastBuildDate)
		VALUES
		(150,'AsiaPac Losses',NULL,'2001-01-01')
	END

	DECLARE @LastIBNRLossBuildDate DATETIME 
	SELECT @LastIBNRLossBuildDate=ISNULL(LastBuildDate,'1987-10-08') FROM ibnr.admin.LastBuild WHERE AllocationSource='AsiaPac Losses';


	
	IF DATEDIFF(HOUR,@LastIBNRLossBuildDate,GETDATE())>8 --OR @CheckCededPol>0
	BEGIN


			SET NOCOUNT ON

			DECLARE @Period_QTR_End VARCHAR(10)		
			SET @Period_QTR_End=REPLACE(@Period,'/','0')

			DECLARE @ITD_Accounting_Period_Date DATETIME = CAST(LEFT(@Period_QTR_End,4) + '-' + RIGHT(@Period_QTR_End,2) +'-01' as DATETIME)

			DELETE IBNR.dbo.AsiaPac_Losses_ITD WHERE SunPeriod=@Period_QTR_End

			INSERT INTO IBNR.dbo.AsiaPac_Losses_ITD
			(
			    SunPeriod,
			    AllocationSource,
			    ActuarialLOB,
			    L04,
			    Rpt1CurCode,
			    GrossResRpt1,
			    GrossPaidRpt1,
			    CededResRpt1,
			    CededPaidRpt1,
				InsertDateTime
			)
			SELECT 
				@Period_QTR_End AS SunPeriod,
				CASE WHEN ISNUMERIC(L04)=1 THEN 'AsiaPac' ELSE 'AsiaPac Cat' END as	 AllocationSource,
				RSC.ActuarialLOB ,
				RSC.L04,
				CASE WHEN ISNULL(RSC.RPTCURR1_CD,'')='' THEN 'USD' ELSE RSC.RPTCURR1_CD END as Rpt1CurCode,
				SUM(CASE WHEN ISNULL(RSC.RPTCURR1_CD,'')='' THEN RSC.clm_res_usd_GL_monthly ELSE RSC.CLM_RES_ORIG * RSC.RPTCURR1 END) as GrossReserveRpt1,
				SUM(CASE WHEN ISNULL(RSC.RPTCURR1_CD,'')='' THEN RSC.CLM_PD_USD ELSE  RSC.CLM_PD_ORIG * RSC.RPTCURR1 END) as GrossPaidRpt1,
				SUM(CASE WHEN ISNULL(RSC.RPTCURR1_CD,'')='' THEN RSC.clm_res_ri_usd_GL_monthly ELSE RSC.CLM_RES_RI_ORIG * RSC.RPTCURR1 END) as CededReserveRpt1,
				SUM(CASE WHEN ISNULL(RSC.RPTCURR1_CD,'')='' THEN RSC.CLM_PD_RI_USD ELSE  RSC.CLM_PD_RI_ORIG  * RSC.RPTCURR1 END) as CededPaidRpt1,
				GETDATE() AS InsertDateTime
			FROM 
				EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RSC INNER JOIN 
				EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL ON RSC.DIRECT_MSTR_PLCY_OID=POL.BE_ID INNER JOIN
				EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_POL ON POL.MSTR_PLCY_CD=ATT_POL.MSTR_PLCY_CD INNER JOIN
				EDW_PREPROD.dbo.ATT_AMOUNT_RETAINED_FLAG RET ON RSC.AMOUNT_RETAINED_FLAG_OID=RET.BE_ID AND RET.END_DATE='12/31/9999' 
			WHERE
					RSC.accounting_period_date <= @ITD_Accounting_Period_Date 
					AND RET.BE_NAME='Not Retained'
					AND RSC.L01 IN ('ALB','ASC','AHC','AOZ') AND isnull(ATT_POL.AwwFlag,'N')='N' 
					AND ISNULL(RSC.CLM_TXN_HDR,'') NOT LIKE 'PROCEDE%HIST%ADJ'
					AND RSC.source_key IN (2,5,6,7,17)
			GROUP BY
				RSC.ActuarialLOB ,
				RSC.L04,
				CASE WHEN ISNUMERIC(L04)=1 THEN 'AsiaPac' ELSE 'AsiaPac Cat' END ,
				CASE WHEN ISNULL(RSC.RPTCURR1_CD,'')='' THEN 'USD' ELSE RSC.RPTCURR1_CD END
    

			UPDATE IBNR.admin.LastBuild SET LastBuildDate=GETDATE() WHERE AllocationSource='AsiaPac Losses';

	END
END						

