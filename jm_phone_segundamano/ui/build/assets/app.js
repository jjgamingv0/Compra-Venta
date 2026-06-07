const resource = typeof GetParentResourceName === 'function' ? GetParentResourceName() : 'jm_phone_segundamano';

let cfg = { currency: '$', minPrice: 100, maxPrice: 50000000, maxDescriptionLength: 220, imageBaseUrl: '', imageExtension: '.png' };
let listings = [];
let myVehicles = [];
let myListings = [];

const $ = (id) => document.getElementById(id);

async function nui(name, data = {}) {
  const res = await fetch(`https://${resource}/${name}`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json; charset=UTF-8' },
    body: JSON.stringify(data)
  });
  return await res.json();
}

function money(n) {
  return `${cfg.currency}${Number(n || 0).toLocaleString('es-ES')}`;
}

function escapeHtml(str) {
  return String(str ?? '').replace(/[&<>"']/g, s => ({ '&':'&amp;', '<':'&lt;', '>':'&gt;', '"':'&quot;', "'":'&#39;' }[s]));
}

function imageFor(item) {
  if (item.image && item.image.length > 5) return item.image;
  const model = String(item.model || item.vehicle_name || '').toLowerCase().replace(/\s+/g, '');
  if (cfg.imageBaseUrl && model) return `${cfg.imageBaseUrl}${model}${cfg.imageExtension || '.png'}`;
  return '';
}

function card(item, mine = false) {
  const img = imageFor(item);
  return `
    <article class="card">
      <div class="vehicle-img">${img ? `<img src="${escapeHtml(img)}" onerror="this.remove();this.parentNode.innerHTML='🚗';" />` : '🚗'}</div>
      <div class="content">
        <div class="top">
          <div>
            <div class="name">${escapeHtml(item.vehicle_name || item.model || 'Vehículo')}</div>
            <div class="plate">${escapeHtml(item.plate || '')}</div>
          </div>
          <div class="price">${money(item.price)}</div>
        </div>
        <p class="desc">${escapeHtml(item.description || 'Sin descripción.')}</p>
        <div class="seller">Vendedor: <b>${escapeHtml(item.seller_name || 'Desconocido')}</b></div>
        <button class="${mine ? 'danger' : 'buy'}" data-id="${item.id}">${mine ? 'Eliminar anuncio' : 'Comprar ahora'}</button>
      </div>
    </article>`;
}

function renderListings() {
  const list = $('list');
  if (!listings.length) {
    list.innerHTML = '<div class="empty">No hay vehículos publicados.</div>';
    return;
  }
  list.innerHTML = `<div class="stats">${listings.length} anuncios activos</div>` + listings.map(i => card(i)).join('');
  list.querySelectorAll('.buy').forEach(btn => btn.addEventListener('click', () => buyListing(btn.dataset.id)));
}

function renderMyListings() {
  const list = $('myList');
  if (!myListings.length) {
    list.innerHTML = '<div class="empty">No tienes anuncios activos.</div>';
    return;
  }
  list.innerHTML = `<div class="stats">${myListings.length} anuncios tuyos</div>` + myListings.map(i => card(i, true)).join('');
  list.querySelectorAll('.danger').forEach(btn => btn.addEventListener('click', () => deleteListing(btn.dataset.id)));
}

function renderVehicles() {
  const select = $('vehicleSelect');
  if (!myVehicles.length) {
    select.innerHTML = '<option value="">No tienes vehículos disponibles</option>';
    return;
  }
  select.innerHTML = '<option value="">Selecciona un vehículo</option>' + myVehicles.map(v =>
    `<option value="${escapeHtml(v.plate)}" data-model="${escapeHtml(v.model)}">${escapeHtml(v.model)} · ${escapeHtml(v.plate)}</option>`
  ).join('');
}

async function loadConfig() {
  const res = await nui('getConfig');
  if (res && res.success) cfg = { ...cfg, ...res };
}

async function loadListings() {
  $('list').innerHTML = '<div class="loading">Cargando anuncios...</div>';
  const res = await nui('getListings', { search: $('search').value || '' });
  if (!res.success) {
    $('list').innerHTML = `<div class="error">${escapeHtml(res.error || 'Error al cargar anuncios')}</div>`;
    return;
  }
  listings = res.data || [];
  renderListings();
}

async function loadMyVehicles() {
  const res = await nui('getMyVehicles');
  if (res.success) {
    myVehicles = res.data || [];
    renderVehicles();
  } else {
    $('vehicleSelect').innerHTML = `<option value="">${escapeHtml(res.error || 'Error')}</option>`;
  }
}

async function loadMyListings() {
  $('myList').innerHTML = '<div class="loading">Cargando tus anuncios...</div>';
  const res = await nui('getMyListings');
  if (!res.success) {
    $('myList').innerHTML = `<div class="error">${escapeHtml(res.error || 'Error')}</div>`;
    return;
  }
  myListings = res.data || [];
  renderMyListings();
}

async function publish() {
  const select = $('vehicleSelect');
  const plate = select.value;
  const model = select.selectedOptions[0]?.dataset?.model || '';
  const price = Number($('price').value || 0);
  const description = $('description').value || '';
  const image = $('image').value || '';

  if (!plate) return alert('Selecciona un vehículo.');
  if (price < cfg.minPrice || price > cfg.maxPrice) return alert(`El precio debe estar entre ${money(cfg.minPrice)} y ${money(cfg.maxPrice)}.`);

  const res = await nui('createListing', { plate, model, price, description, image });
  if (!res.success) return alert(res.error || 'No se pudo publicar.');
  $('price').value = ''; $('description').value = ''; $('image').value = '';
  await loadListings(); await loadMyListings();
  switchTab('mine');
}

async function buyListing(id) {
  const item = listings.find(x => String(x.id) === String(id));
  if (!item) return;
  if (!confirm(`¿Comprar ${item.vehicle_name || item.model} por ${money(item.price)}?`)) return;
  const res = await nui('buyListing', { id });
  if (!res.success) return alert(res.error || 'No se pudo comprar.');
  await loadListings(); await loadMyVehicles(); await loadMyListings();
}

async function deleteListing(id) {
  const btn = document.querySelector(`.danger[data-id="${id}"]`);
  if (btn) {
    btn.disabled = true;
    btn.textContent = 'Eliminando...';
  }

  const res = await nui('deleteListing', { id: Number(id) });

  if (!res.success) {
    if (btn) {
      btn.disabled = false;
      btn.textContent = 'Eliminar anuncio';
    }
    return alert(res.error || 'No se pudo eliminar.');
  }

  await loadListings();
  await loadMyListings();
}

function switchTab(tab) {
  document.querySelectorAll('.tab').forEach(b => b.classList.toggle('active', b.dataset.tab === tab));
  document.querySelectorAll('.panel').forEach(p => p.classList.toggle('active', p.id === tab));
  if (tab === 'sell') loadMyVehicles();
  if (tab === 'mine') loadMyListings();
}

document.addEventListener('DOMContentLoaded', async () => {
  document.querySelectorAll('.tab').forEach(b => b.addEventListener('click', () => switchTab(b.dataset.tab)));
  $('refresh').addEventListener('click', loadListings);
  $('search').addEventListener('input', () => {
    clearTimeout(window.__searchTimer);
    window.__searchTimer = setTimeout(loadListings, 250);
  });
  $('publish').addEventListener('click', publish);
  await loadConfig();
  await loadListings();
  await loadMyVehicles();
  await loadMyListings();
});
