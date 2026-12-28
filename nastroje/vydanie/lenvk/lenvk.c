// Lenivý medzičlánok pre Vulkan (len na fotenie v tomto stroji bez grafickej karty):
// grafické pipeline sa v ovládači vytvoria, až keď sa nimi naozaj kreslí – hra ich pripravuje stovky vopred.
#define _GNU_SOURCE
#include <vulkan/vulkan.h>
#include <dlfcn.h>
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
static PFN_vkGetInstanceProcAddr rGIPA; static PFN_vkGetDeviceProcAddr rGDPA; static VkDevice DEV; static VkInstance INST;
static PFN_vkCreateGraphicsPipelines rCGP; static PFN_vkCreateComputePipelines rCCP; static PFN_vkCmdBindPipeline rBind; static PFN_vkDestroyPipeline rDP;
static pthread_mutex_t M=PTHREAD_MUTEX_INITIALIZER; static int nG,nC,nR,nE;
typedef struct { VkDevice dev; VkPipeline real; int druh; VkPipelineCache cache; VkGraphicsPipelineCreateInfo g; VkComputePipelineCreateInfo c; } Len;
static void* kop(const void*p,size_t n){ if(!p||!n) return NULL; void*q=malloc(n); memcpy(q,p,n); return q; }
static int zle;
static void* retaz(const void*p){ // známe rozšírenia, ostatné → vytvoriť hneď
  if(!p) return NULL; const VkBaseInStructure*b=p; VkBaseOutStructure*q=NULL;
  switch(b->sType){
    case VK_STRUCTURE_TYPE_PIPELINE_RENDERING_CREATE_INFO: { VkPipelineRenderingCreateInfo*r=kop(p,sizeof *r); r->pColorAttachmentFormats=kop(r->pColorAttachmentFormats,r->colorAttachmentCount*sizeof(VkFormat)); q=(void*)r; break; }
    case VK_STRUCTURE_TYPE_PIPELINE_FRAGMENT_SHADING_RATE_STATE_CREATE_INFO_KHR: q=kop(p,sizeof(VkPipelineFragmentShadingRateStateCreateInfoKHR)); break;
    case VK_STRUCTURE_TYPE_PIPELINE_SHADER_STAGE_REQUIRED_SUBGROUP_SIZE_CREATE_INFO: q=kop(p,sizeof(VkPipelineShaderStageRequiredSubgroupSizeCreateInfo)); break;
    case VK_STRUCTURE_TYPE_SHADER_MODULE_CREATE_INFO: { VkShaderModuleCreateInfo*r=kop(p,sizeof *r); r->pCode=kop(r->pCode,r->codeSize); q=(void*)r; break; }
    default: zle++; fprintf(stderr,"LENVK neznáme rozšírenie %d\n",b->sType); return NULL; }
  q->pNext=retaz(b->pNext); return q; }
static VkPipelineShaderStageCreateInfo* stupne(const VkPipelineShaderStageCreateInfo*s,uint32_t n){
  VkPipelineShaderStageCreateInfo*q=kop(s,n*sizeof *q);
  for(uint32_t i=0;i<n;i++){ q[i].pNext=retaz(q[i].pNext); q[i].pName=strdup(q[i].pName);
    if(q[i].pSpecializationInfo){ VkSpecializationInfo*z=kop(q[i].pSpecializationInfo,sizeof *z); z->pMapEntries=kop(z->pMapEntries,z->mapEntryCount*sizeof(VkSpecializationMapEntry)); z->pData=kop(z->pData,z->dataSize); q[i].pSpecializationInfo=z; } }
  return q; }
#define K1(T,pole) T*pole=(T*)(q->pole?kop(q->pole,sizeof(T)):NULL); q->pole=pole; if(pole) pole->pNext=retaz(pole->pNext)
static void kopG(VkGraphicsPipelineCreateInfo*q){
  q->pNext=retaz(q->pNext); q->pStages=stupne(q->pStages,q->stageCount);
  K1(VkPipelineVertexInputStateCreateInfo,pVertexInputState); if(pVertexInputState){ pVertexInputState->pVertexBindingDescriptions=kop(pVertexInputState->pVertexBindingDescriptions,pVertexInputState->vertexBindingDescriptionCount*sizeof(VkVertexInputBindingDescription)); pVertexInputState->pVertexAttributeDescriptions=kop(pVertexInputState->pVertexAttributeDescriptions,pVertexInputState->vertexAttributeDescriptionCount*sizeof(VkVertexInputAttributeDescription)); }
  K1(VkPipelineInputAssemblyStateCreateInfo,pInputAssemblyState); K1(VkPipelineTessellationStateCreateInfo,pTessellationState);
  K1(VkPipelineViewportStateCreateInfo,pViewportState); if(pViewportState){ pViewportState->pViewports=kop(pViewportState->pViewports,pViewportState->viewportCount*sizeof(VkViewport)); pViewportState->pScissors=kop(pViewportState->pScissors,pViewportState->scissorCount*sizeof(VkRect2D)); }
  K1(VkPipelineRasterizationStateCreateInfo,pRasterizationState); K1(VkPipelineMultisampleStateCreateInfo,pMultisampleState); if(pMultisampleState) pMultisampleState->pSampleMask=kop(pMultisampleState->pSampleMask,sizeof(VkSampleMask)*((pMultisampleState->rasterizationSamples+31)/32));
  K1(VkPipelineDepthStencilStateCreateInfo,pDepthStencilState); K1(VkPipelineColorBlendStateCreateInfo,pColorBlendState); if(pColorBlendState) pColorBlendState->pAttachments=kop(pColorBlendState->pAttachments,pColorBlendState->attachmentCount*sizeof(VkPipelineColorBlendAttachmentState));
  K1(VkPipelineDynamicStateCreateInfo,pDynamicState); if(pDynamicState) pDynamicState->pDynamicStates=kop(pDynamicState->pDynamicStates,pDynamicState->dynamicStateCount*sizeof(VkDynamicState)); }
static VkResult VKAPI_CALL CGP(VkDevice d,VkPipelineCache ca,uint32_t n,const VkGraphicsPipelineCreateInfo*ci,const VkAllocationCallbacks*al,VkPipeline*out){
  for(uint32_t i=0;i<n;i++){ Len*l=calloc(1,sizeof *l); l->druh=1; l->dev=d; l->cache=ca; l->g=ci[i]; int z0=zle; kopG(&l->g); nG++;
    if(zle!=z0){ nE++; VkResult r=rCGP(d,ca,1,&ci[i],NULL,&l->real); if(r) return r; }
    out[i]=(VkPipeline)l; } return VK_SUCCESS; }
static VkResult VKAPI_CALL CCP(VkDevice d,VkPipelineCache ca,uint32_t n,const VkComputePipelineCreateInfo*ci,const VkAllocationCallbacks*al,VkPipeline*out){
  for(uint32_t i=0;i<n;i++){ Len*l=calloc(1,sizeof *l); l->druh=2; l->dev=d; l->cache=ca; l->c=ci[i]; int z0=zle; l->c.pNext=retaz(ci[i].pNext); VkPipelineShaderStageCreateInfo*s=stupne(&ci[i].stage,1); l->c.stage=*s; nC++;
    if(zle!=z0||getenv("LENVK_VYPOCTY")){ nE++; VkResult r=rCCP(d,ca,1,&ci[i],NULL,&l->real); if(r) return r; }
    out[i]=(VkPipeline)l; } return VK_SUCCESS; }
static void VKAPI_CALL BIND(VkCommandBuffer cb,VkPipelineBindPoint bp,VkPipeline p){ Len*l=(Len*)p;
  if(!l->real){ pthread_mutex_lock(&M); if(!l->real){ VkPipeline r=0; VkResult e= l->druh==1? rCGP(l->dev,VK_NULL_HANDLE,1,&l->g,NULL,&r): rCCP(l->dev,VK_NULL_HANDLE,1,&l->c,NULL,&r); if(e) fprintf(stderr,"LENVK chyba %d\n",e); l->real=r; nR++; if(nR%50==0) fprintf(stderr,"LENVK pripravené %d graf. + %d výpočt., naozaj vytvorené %d\n",nG,nC,nR);} pthread_mutex_unlock(&M); }
  rBind(cb,bp,l->real); }
static void VKAPI_CALL DP(VkDevice d,VkPipeline p,const VkAllocationCallbacks*al){ Len*l=(Len*)p; if(l&&l->real) rDP(d,l->real,NULL); }
static void VKAPI_CALL DSM(VkDevice d,VkShaderModule m,const VkAllocationCallbacks*al){}
static void VKAPI_CALL DRP(VkDevice d,VkRenderPass m,const VkAllocationCallbacks*al){}
static void VKAPI_CALL DPL(VkDevice d,VkPipelineLayout m,const VkAllocationCallbacks*al){}
static VkResult VKAPI_CALL CI(const VkInstanceCreateInfo*i,const VkAllocationCallbacks*a,VkInstance*o){ VkResult r=((PFN_vkCreateInstance)rGIPA(NULL,"vkCreateInstance"))(i,a,o); if(!r) INST=*o; return r; }
static VkResult VKAPI_CALL CD(VkPhysicalDevice p,const VkDeviceCreateInfo*i,const VkAllocationCallbacks*a,VkDevice*o){
  VkResult r=((PFN_vkCreateDevice)rGIPA(INST,"vkCreateDevice"))(p,i,a,o); if(r) return r; DEV=*o; rGDPA=(void*)rGIPA(INST,"vkGetDeviceProcAddr");
  rCGP=(void*)rGDPA(DEV,"vkCreateGraphicsPipelines"); rCCP=(void*)rGDPA(DEV,"vkCreateComputePipelines"); rBind=(void*)rGDPA(DEV,"vkCmdBindPipeline"); rDP=(void*)rGDPA(DEV,"vkDestroyPipeline"); return r; }
static PFN_vkVoidFunction moje(const char*n){
#define F(m,f) if(!strcmp(n,m)) return (PFN_vkVoidFunction)f;
  F("vkCreateGraphicsPipelines",CGP) F("vkCreateComputePipelines",CCP) F("vkCmdBindPipeline",BIND) F("vkDestroyPipeline",DP) F("vkDestroyShaderModule",DSM) F("vkDestroyRenderPass",DRP) F("vkDestroyPipelineLayout",DPL) F("vkCreateInstance",CI) F("vkCreateDevice",CD) return NULL; }
static PFN_vkVoidFunction VKAPI_CALL GDPA(VkDevice d,const char*n){ PFN_vkVoidFunction f=moje(n); return f?f:rGDPA(d,n); }
__attribute__((visibility("default"))) PFN_vkVoidFunction VKAPI_CALL vkGetInstanceProcAddr(VkInstance i,const char*n){
  if(!rGIPA){ void*h=dlopen("/usr/lib/x86_64-linux-gnu/libvulkan.so.1.3.275",RTLD_NOW|RTLD_LOCAL); rGIPA=(void*)dlsym(h,"vkGetInstanceProcAddr"); }
  if(!strcmp(n,"vkGetInstanceProcAddr")) return (PFN_vkVoidFunction)vkGetInstanceProcAddr;
  if(!strcmp(n,"vkGetDeviceProcAddr")){ if(!rGDPA&&i) rGDPA=(void*)rGIPA(i,n); return (PFN_vkVoidFunction)GDPA; }
  PFN_vkVoidFunction f=moje(n); return f?f:rGIPA(i,n); }
__attribute__((destructor)) static void koniec(void){ fprintf(stderr,"LENVK spolu: %d graf. + %d výpočt. pripravených, vytvorené %d, hneď %d\n",nG,nC,nR,nE); }
