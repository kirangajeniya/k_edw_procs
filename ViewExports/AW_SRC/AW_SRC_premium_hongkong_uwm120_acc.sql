
--SELECT TOP 10 * FROM premium_hongkong.uwm120_acc


CREATE VIEW premium_hongkong.uwm120_acc
AS

/*****************************************************************************
**		Name:	premium_hongkong.uwm120_acc.sql
**		Desc:	This script creates the premium_hongkong.uwm120_acc view.
**          This view contains uwm120 data from 2013 onwards and is used by
**          the accumulation procs.
**
**		Date:	    	Author:			       Description:
**		----------	-----------------  ---------------------------------------
**    07/05/2016  Robert Mc Gonigle  Initial version.
**                                   AccuRev 2512. INC0296568, CCB #7146.
******************************************************************************/
SELECT u120.policy
      ,u120.rencnt
      ,u120.endcnt
      ,u120.riskgp
      ,u120.riskno
      ,u120.fptr01
      ,u120.bptr01
      ,u120.fptr02
      ,u120.bptr02
      ,u120.fptr03
      ,u120.bptr03
      ,u120.fptr04
      ,u120.bptr04
      ,u120.styp20
      ,u120.sval20
      ,u120.class
      ,u120.sicurr
      ,u120.siexch
      ,u120.fptr08
      ,u120.r_text
      ,u120.rskdel
      ,u120.gap_r
      ,u120.dl1_r
      ,u120.dl2_r
      ,u120.dl3_r
      ,u120.rstp_r
      ,u120.rfee_r
      ,u120.rtax_r
      ,u120.prem_r
      ,u120.com1_r
      ,u120.com2_r
      ,u120.com3_r
      ,u120.com4_r
      ,u120.com1p
      ,u120.com2p
      ,u120.com3p
      ,u120.com4p
      ,u120.com1ae
      ,u120.com2ae
      ,u120.com3ae
      ,u120.com4ae
      ,u120.bptr08
      ,u120.sigr
      ,u120.sico
      ,u120.sist
      ,u120.sifac
      ,u120.sitty
      ,u120.siqs
      ,u120.pdco
      ,u120.pdst
      ,u120.pdfac
      ,u120.pdtty
      ,u120.pdqs
      ,u120.comco
      ,u120.comst
      ,u120.comfac
      ,u120.comtty
      ,u120.comqs
      ,u120.stmpae
      ,u120.feeae
      ,u120.taxae
      ,u120.fptr09
      ,u120.bptr09
      ,u120.per1ae
      ,u120.per2ae
      ,u120.per3ae
      ,u120.per4ae
      ,u120.fptr10
      ,u120.bptr10
  FROM [AW_SRC].[premium_hongkong].[uwm100_delta] u100 (NOLOCK)
  JOIN [AW_SRC].[premium_hongkong].[uwm120_delta] u120 (NOLOCK)
  ON u100.policy = u120.policy
  AND u100.rencnt = u120.rencnt
  AND u100.endcnt = u120.endcnt
  WHERE u100.archived = 0
  AND u120.archived = 0
  AND u100.trndat >= '2013-01-01'

