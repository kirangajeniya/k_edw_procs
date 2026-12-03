-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_ofac_unified_cl_rebaseline


CREATE Procedure dbo.usp_load_ofac_unified_cl_rebaseline

AS
BEGIN
	IF OBJECT_ID('tempdb..[#temp_glb_name_and_Country]') IS NOT NULL DROP TABLE #temp_glb_name_and_Country
	IF OBJECT_ID('tempdb..[#temp_glb_name]') IS NOT NULL DROP TABLE #temp_glb_name
	IF OBJECT_ID('tempdb..[#temp_glb_country]') IS NOT NULL DROP TABLE #temp_glb_country
	IF OBJECT_ID('tempdb..[#temp_rebaseline]') IS NOT NULL DROP TABLE #temp_rebaseline

	Select * into #temp_rebaseline from ofac_compliance_link_data_rebaseline;



	------------------------Deactivate records-------------------------
	with cte1_global as (
		Select distinct companycode from #temp_rebaseline where isactive='A' and Datasetname='Default'
		EXCEPT
		Select distinct companycode from dbo.OFAC_ENTITY_MASTER where isactive=1 and iscurrent=1 
		and feedname not in ('Only_Singapore_feed','Only_Lloyds_feed'))
		insert into ofac_unified_rebaseline_result (CL_companycode,comment) 
		Select companycode,'Records available in Compliance Link - Deactivate records' from cte1_global;

	------------------------Activate records-------------------------

	with cte2_global as 
        (
        Select distinct companycode from OFAC_ENTITY_MASTER where isactive=1 and iscurrent=1
        EXCEPT
        Select distinct companycode from #temp_rebaseline where isactive='A' and Datasetname='Default'
        )
		insert into ofac_unified_rebaseline_result (CL_companycode,comment)
		Select companycode,'Records available in Unified Link - Activate records' from cte2_global;

	-----------------------Global Modify---------------------------
	
	----------------------CompanyLegalname and Country both are different----------------------------

		Select distinct cl.companylegalname,cl.companycode,cl.country,ofem.companylegalname as ETM_Companylegalname
		,ofem.companycode as ETM_companycode,ofem.country as ETM_country,'Difference in CompanyLegalName and Country' as Comment 
		into #temp_glb_name_and_Country from #temp_rebaseline cl 
		inner join ofac_entity_master ofem on cl.companycode=ofem.CompanyCode
		where (ISNULL(cl.companylegalname,'') <> ISNULL(ofem.Companylegalname,'') and ISNULL(cl.country,'') <> ISNULL(ofem.country,''))
		and cl.isactive='A' and cl.Datasetname='Default' and ofem.isactive=1 and ofem.iscurrent=1 and ofem.feedname not in ('Only_Singapore_feed','Only_Lloyds_feed')
		
	--------------------Delete records of code already taken in above result----------------------

		Delete from #temp_rebaseline where isactive='A' and Datasetname='Default' and companycode in (Select companycode from #temp_glb_name_and_Country)

	----------------------CompanyLegalname is different----------------------------		
		
		Select distinct cl.companylegalname,cl.companycode,cl.country,ofem.companylegalname as ETM_Companylegalname
		,ofem.companycode as ETM_companycode,ofem.country as ETM_country,'Difference in CompanyLegalName' as Comment 
		into #temp_glb_name from #temp_rebaseline cl 
		inner join ofac_entity_master ofem on cl.companycode=ofem.CompanyCode
		where (ISNULL(cl.companylegalname,'') <> ISNULL(ofem.Companylegalname,''))
		and cl.isactive='A' and cl.Datasetname='Default' and ofem.isactive=1 and ofem.iscurrent=1 and ofem.feedname not in ('Only_Singapore_feed','Only_Lloyds_feed')
		
	--------------------Delete records of code already taken in above result----------------------

		Delete from #temp_rebaseline where isactive='A' and Datasetname='Default' and companycode in (Select companycode from #temp_glb_name)

	----------------------Country is different----------------------------
	
		Select distinct cl.companylegalname,cl.companycode,cl.country,ofem.companylegalname as ETM_Companylegalname
		,ofem.companycode as ETM_companycode,ofem.country as ETM_country,'Difference in  Country' as Comment 
		into #temp_glb_country from #temp_rebaseline cl 
		inner join ofac_entity_master ofem on cl.companycode=ofem.CompanyCode
		where ( ISNULL(cl.country,'') <> ISNULL(ofem.country,''))
		and cl.isactive='A' and cl.Datasetname='Default' and ofem.isactive=1 and ofem.iscurrent=1 and ofem.feedname not in ('Only_Singapore_feed','Only_Lloyds_feed')
		
	Insert into ofac_unified_rebaseline_result (CL_Companylegalname,CL_companycode,CL_country,EMT_Companylegalname,EMT_companycode,EMT_country,Comment)
	Select * from #temp_glb_name_and_Country
	UNION ALL
	Select * from #temp_glb_name
	UNION ALL
	Select * from #temp_glb_country;

END;