const menu=document.querySelector('.menu'),nav=document.querySelector('nav');
menu.addEventListener('click',()=>{const open=nav.classList.toggle('open');menu.setAttribute('aria-expanded',String(open));});
document.querySelectorAll('nav a').forEach(a=>a.addEventListener('click',()=>nav.classList.remove('open')));
document.querySelector('#year').textContent=new Date().getFullYear();

const API_BASE=(window.SITE_CONFIG?.API_BASE_URL||'').replace(/\/+$/,'');
async function apiGet(path){
  if(!API_BASE) return null;
  const response=await fetch(API_BASE+path,{headers:{Accept:'application/json'}});
  if(!response.ok) throw new Error('Catalogue API request failed');
  return response.json();
}
function textNode(parent,tag,className,value){
  const node=document.createElement(tag);
  if(className) node.className=className;
  node.textContent=value??'';
  parent.appendChild(node);
  return node;
}
async function loadCatalogue(){
  if(!API_BASE) return;
  const grid=document.querySelector('#product-grid');
  try{
    const result=await apiGet('/api/v1/storefront/products?limit=24');
    grid.replaceChildren();
    if(!result?.data?.length){
      textNode(grid,'p','','Our catalogue is being updated. Please check back soon.');
      return;
    }
    result.data.forEach(product=>{
      const card=document.createElement('article');
      if(Array.isArray(product.image_urls)&&product.image_urls[0]){
        const image=document.createElement('img');
        image.src=product.image_urls[0]; image.alt=product.name; image.loading='lazy';
        card.appendChild(image);
      }
      const info=document.createElement('div'); info.className='product-info';
      textNode(info,'h3','',product.name);
      if(product.description) textNode(info,'p','',product.description);
      if(product.price!==null&&product.price!==undefined){
        const price=Number(product.price);
        textNode(info,'p','',Number.isFinite(price)?new Intl.NumberFormat(undefined,{style:'currency',currency:product.currency||'USD'}).format(price):'');
      }
      const button=textNode(info,'button','', 'Enquire about this');
      button.type='button';
      button.addEventListener('click',()=>{
        document.querySelector('#contact textarea').value='I would like more information about: '+product.name;
        document.querySelector('#contact').scrollIntoView({behavior:'smooth'});
      });
      card.appendChild(info); grid.appendChild(card);
    });
  }catch(error){
    console.warn('Store catalogue is temporarily unavailable.',error);
    grid.replaceChildren();
    textNode(grid,'p','','The catalogue is temporarily unavailable. Please contact the company for assistance.');
  }
}
loadCatalogue();

document.querySelector('#enquiry-form').addEventListener('submit',e=>{
  e.preventDefault();
  const d=new FormData(e.currentTarget);
  const subject=encodeURIComponent('Website enquiry from '+d.get('name'));
  const body=encodeURIComponent('Name: '+d.get('name')+'\nEmail: '+d.get('email')+'\n\nEnquiry:\n'+d.get('message'));
  const destination=window.SITE_CONFIG?.CONTACT_EMAIL||'';
  if(!destination){
    alert('The company contact email has not yet been configured. Please use the contact details provided by the company.');
    return;
  }
  location.href='mailto:'+encodeURIComponent(destination)+'?subject='+subject+'&body='+body;
});