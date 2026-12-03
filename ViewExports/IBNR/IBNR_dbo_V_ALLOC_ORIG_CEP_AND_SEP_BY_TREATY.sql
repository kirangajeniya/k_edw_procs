
CREATE VIEW dbo.V_ALLOC_ORIG_CEP_AND_SEP_BY_TREATY
AS
    /**********************************************************************************
	**		Name:	dbo.tbl_ep_gp
	**		Desc:	A view to be used by cognos for reporting purposes
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		09/29/2011		Neil Reilly		earnings view
	**		02/09/2012		Tom Pickrell	add subjectpremium to view
*/
SELECT 
	T2.FINTREATY collate database_default FinTreaty,
	Sum(CededEarnedPrem) as ORIGINALCEP,
	SUM(SubjectEarnPrem) as ORIGINALSUBJECTEARNEDPREM
FROM 
	--IBNR.dbo.EDW_ALLOC_CEDED_PREM_CURRQTR
	IBNR.dbo.IBNR_History_SwingRated T1 INNER JOIN
	EDW_PREPROD.dbo.LOOKUP_DRAGON_RI_TREATY T2 ON T1.CededPolicyNumber=T2.EDW_CededPolicyNumber COLLATE DATABASE_DEFAULT
WHERE 
	SunPeriod in (SELECT MAX(SunPeriod) FROM IBNR.dbo.IBNR_History_SwingRated)
GROUP BY 
	T2.FinTreaty  collate database_default



