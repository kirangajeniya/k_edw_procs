
CREATE VIEW rt.ZUELDF00_EndorsementLog
AS

/*****************************************************************************
**		Name:	rt.ZUELDF00_EndorsementLog.sql
**		Desc:	This script creates the rt.ZUELDF00_EndorsementLog view.
**
**		Date:	    	Author:			       Description:
**		----------	-----------------  ---------------------------------------
**		03/05/2016	Robert Mc Gonigle  Initial version.
**                                   AccuRev 2219. INC0281705, CCB #6776.
******************************************************************************/
  SELECT 
	     ELELNC
	    ,ELELED
	    ,ELELST
	    ,ELDTSE
	    ,ELMANU
	    ,ELMASE
	    ,ELEDNO
	    ,ELETCD
	    ,ELELAN
	    ,ELELAF
	    ,ELELRI
	    ,ELELMS FROM AW_SRC.genius.ZUELDF00_EndorsementLog (NOLOCK) WHERE deleted_from_source IS NULL

