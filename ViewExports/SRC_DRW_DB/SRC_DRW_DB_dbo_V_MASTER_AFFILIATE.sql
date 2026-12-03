
CREATE VIEW dbo.V_MASTER_AFFILIATE
AS
    /**********************************************************************************
	**		Name:	dbo.V_MASTER_AFFILIATE
	**		Desc:	A view to be used for Allied Worldwide data from dragon
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		09/10/2013		Tom Pickrell		Initial release
	**
	**		
	**********************************************************************************/

	SELECT SUBID
		  ,SUBACCID
		  ,ACCNAME
		  ,POLICYNUMBER
		  ,BRANCHCODE
		  ,BRANCHDESC
		  ,SUBSTATUS
		  ,SUBEFFDATE
		  ,SUBEXPDATE
		  ,PRODUCTCODE
		  ,SUBPRODUCT
		  ,SUBUNDNAME
		  ,SUBPREMIUM
		  ,MASTER_AFFILIATE
		  ,MASTER_POLICY_NUMBER
		  ,MASTERASSUREDNAME
		  ,MASTERBRANCHCODE
		  ,MASTER_BRANCH
		  ,MASTER_DEPT
		  ,MASTER_DEPT_CODE
		  ,MASTERBUSINESSTYPECODE
		  ,MASTER_TYPE
		  ,SUBDEPT
		  ,SUBDEPTCODE
		  ,SUBTYPECODE
		  ,SUBTYPEDESC
		  ,TIED_IN_LIMITS
		  ,TIED_IN_LIMITS_INSTRUCTIONS
		  ,MASTER_EFF_DATE
	  FROM AW_SRC.darwin.V_MASTER_AFFILIATE


